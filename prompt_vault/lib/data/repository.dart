import 'package:material_ui/material_ui.dart';

import '../core/util/diff.dart';
import 'models.dart';
import 'seed.dart';

/// 内存语料库：收藏 / 置顶 / 搜索 / 标签过滤 / 版本 diff。
/// 全部同步、零 IO、零网络（离线优先，§5.2）。
class PromptRepository extends ChangeNotifier {
  PromptRepository({
    List<PromptEntry>? entries,
    List<PromptProvider>? providers,
    List<NewsItem>? news,
    List<NewsChannel>? channels,
  })  : _entries = List<PromptEntry>.of(entries ?? seedEntries),
        providers = List<PromptProvider>.unmodifiable(providers ?? seedProviders),
        _news = List<NewsItem>.of(news ?? seedNews),
        channels = List<NewsChannel>.of(channels ?? seedNewsChannels);

  final List<PromptEntry> _entries;
  final List<NewsItem> _news;

  final List<PromptProvider> providers;
  List<NewsChannel> channels;

  /// 首屏统计（写死真源，M2 由 manifest 生成）。
  int get totalEntries => kTotalEntries;
  int get totalProviders => kTotalProviders;
  String get corpusSize => kCorpusSize;
  String get lastSync => '2026-01-12 06:12';

  List<PromptEntry> get entries => List<PromptEntry>.unmodifiable(_entries);

  List<PromptEntry> get pinnedEntries =>
      _entries.where((PromptEntry e) => e.pinned).toList(growable: false);

  List<PromptEntry> get starredEntries =>
      _entries.where((PromptEntry e) => e.starred).toList(growable: false);

  List<PromptEntry> get recentEntries {
    final list = List<PromptEntry>.of(_entries)
      ..sort((PromptEntry a, PromptEntry b) => b.updatedAt.compareTo(a.updatedAt));
    return list.take(6).toList(growable: false);
  }

  PromptEntry? bySlug(String slug) {
    for (final e in _entries) {
      if (e.slug == slug) return e;
    }
    return null;
  }

  /// 全部标签（按出现次数降序）。
  List<String> get allTags {
    final counts = <String, int>{};
    for (final e in _entries) {
      for (final t in e.tags) {
        counts[t] = (counts[t] ?? 0) + 1;
      }
    }
    final tags = counts.keys.toList()
      ..sort((String a, String b) {
        final c = counts[b]!.compareTo(counts[a]!);
        return c != 0 ? c : a.compareTo(b);
      });
    return tags;
  }

  void toggleStar(String slug) {
    final i = _entries.indexWhere((PromptEntry e) => e.slug == slug);
    if (i < 0) return;
    final e = _entries[i];
    _entries[i] = e.copyWith(starred: !e.starred);
    notifyListeners();
  }

  void togglePin(String slug) {
    final i = _entries.indexWhere((PromptEntry e) => e.slug == slug);
    if (i < 0) return;
    final e = _entries[i];
    _entries[i] = e.copyWith(pinned: !e.pinned);
    notifyListeners();
  }

  List<PromptEntry> filterByTag(String? tag) {
    if (tag == null || tag.isEmpty) return entries;
    return _entries
        .where((PromptEntry e) => e.tags.contains(tag))
        .toList(growable: false);
  }

  /// 收藏页：置顶优先，其次按更新时间倒序；tag 可叠加过滤。
  List<PromptEntry> favorites({bool pinnedOnly = false, String? tag}) {
    final list = _entries.where((PromptEntry e) => e.starred).where((PromptEntry e) {
      if (pinnedOnly && !e.pinned) return false;
      if (tag != null && tag.isNotEmpty && !e.tags.contains(tag)) return false;
      return true;
    }).toList();
    list.sort((PromptEntry a, PromptEntry b) {
      if (a.pinned != b.pinned) return a.pinned ? -1 : 1;
      return b.updatedAt.compareTo(a.updatedAt);
    });
    return list;
  }

  // ── 新闻 ────────────────────────────────────────────────────────────────

  List<NewsItem> get news => List<NewsItem>.unmodifiable(_news);

  List<NewsItem> newsByChannel(String id) {
    if (id == 'all') {
      final list = List<NewsItem>.of(_news);
      list.sort((NewsItem a, NewsItem b) {
        if (a.pinned != b.pinned) return a.pinned ? -1 : 1;
        return 0;
      });
      return list;
    }
    return _news.where((NewsItem n) => n.channel == id).toList(growable: false);
  }

  int get totalUnread =>
      channels.fold<int>(0, (int sum, NewsChannel c) => sum + c.unread);

  void markChannelRead(String id) {
    final i = channels.indexWhere((NewsChannel c) => c.id == id);
    if (i < 0 || channels[i].unread == 0) return;
    final next = List<NewsChannel>.of(channels)
      ..[i] = NewsChannel(
        id: channels[i].id,
        name: channels[i].name,
        unread: 0,
      );
    channels = next;
    notifyListeners();
  }

  // ── 搜索 ────────────────────────────────────────────────────────────────

  /// 内存搜索：标题权重 6 / 标签 3 / 摘要 2 / 正文 1。空查询返回最近更新。
  List<SearchHit> search(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) {
      return recentEntries
          .map((PromptEntry e) => SearchHit(
                entry: e,
                titleRanges: const <TextRange>[],
                summaryRanges: const <TextRange>[],
                score: 0,
              ))
          .toList(growable: false);
    }

    final hits = <SearchHit>[];
    for (final e in _entries) {
      var score = 0.0;
      final titleRanges = _ranges(e.title, q);
      final summaryRanges = _ranges(e.summary, q);

      if (titleRanges.isNotEmpty) score += 6 * titleRanges.length;
      if (e.title.toLowerCase().startsWith(q)) score += 8;
      if (summaryRanges.isNotEmpty) score += 2 * summaryRanges.length;
      for (final t in e.tags) {
        if (t.toLowerCase().contains(q)) score += 3;
      }
      if (e.provider.toLowerCase().contains(q)) score += 2;
      final bodyHits = _ranges(e.body, q).length;
      if (bodyHits > 0) score += 1 + bodyHits * 0.2;

      if (score > 0) {
        hits.add(SearchHit(
          entry: e,
          titleRanges: titleRanges,
          summaryRanges: summaryRanges,
          score: score,
        ));
      }
    }
    hits.sort((SearchHit a, SearchHit b) => b.score.compareTo(a.score));
    return hits;
  }

  /// 搜索建议（标签 / 提供方前缀）。
  List<String> suggestions(String query, {int limit = 4}) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return const <String>[];
    final out = <String>[];
    for (final t in allTags) {
      if (t.toLowerCase().contains(q) && out.length < limit) out.add(t);
    }
    for (final p in providers) {
      if (p.name.toLowerCase().contains(q) && out.length < limit) out.add(p.name);
    }
    return out;
  }

  /// 版本对比（旧 → 新）。
  DiffResult diffFor(String slug, int fromIndex, int toIndex) {
    final e = bySlug(slug);
    if (e == null || e.versions.length < 2) {
      return const DiffResult(lines: <DiffLine>[], stat: DiffStat(0, 0), hunks: 0);
    }
    final v = e.versions;
    final from = v[fromIndex.clamp(0, v.length - 1)];
    final to = v[toIndex.clamp(0, v.length - 1)];
    return diffLines(from.body, to.body);
  }

  /// 变量替换：`{{name}}` → 值；`{{currentDateTime}}` 无值时用当前时间。
  String renderBody(PromptEntry entry, Map<String, String> values) {
    var out = entry.body;
    for (final v in entry.vars) {
      final raw = values[v.name] ?? v.initial;
      final value = raw.isEmpty && v.name == 'currentDateTime' ? _now() : raw;
      out = out.replaceAll('{{${v.name}}}', value.isEmpty ? '{{${v.name}}}' : value);
    }
    return out;
  }

  static String _now() {
    final n = DateTime.now();
    String two(int x) => x.toString().padLeft(2, '0');
    return '${n.year}-${two(n.month)}-${two(n.day)} ${two(n.hour)}:${two(n.minute)}';
  }

  static List<TextRange> _ranges(String text, String q) {
    if (q.isEmpty) return const <TextRange>[];
    final lower = text.toLowerCase();
    final out = <TextRange>[];
    var from = 0;
    while (true) {
      final i = lower.indexOf(q, from);
      if (i < 0) break;
      out.add(TextRange(start: i, end: i + q.length));
      from = i + q.length;
      if (out.length > 20) break;
    }
    return out;
  }
}

/// 作用域：`RepoScope.of(context)` 拿仓库，页面据此重建。
class RepoScope extends InheritedNotifier<PromptRepository> {
  const RepoScope({
    super.key,
    required PromptRepository repo,
    required super.child,
  }) : super(notifier: repo);

  static PromptRepository of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<RepoScope>();
    assert(scope != null, 'RepoScope 未挂载');
    return scope!.notifier!;
  }

  static PromptRepository read(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<RepoScope>();
    assert(scope != null, 'RepoScope 未挂载');
    return scope!.notifier!;
  }
}
