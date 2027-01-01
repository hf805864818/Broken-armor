import 'package:material_ui/material_ui.dart';

import '../../core/motion/haptics.dart';
import '../../core/motion/spring.dart';
import '../../core/theme/tokens.dart';
import '../../core/theme/typography.dart';
import '../../core/util/design_scale.dart';
import '../../data/models.dart';
import '../../data/repository.dart';
import '../../l10n/gen/app_localizations.dart';
import '../home/widgets/entry_tile.dart';
import '../shell/root_shell.dart';
import 'widgets/fav_segment.dart';
import 'widgets/swipe_actions.dart';

/// 收藏页（屏 03）：页头 → 分段 → 标签过滤 → 置顶条 → 条目卡。
///
/// v1.7：顶部固定，条目区换成 3 页 [PageView]，左右滑即可切「全部 / 最近 / 置顶」；
/// 单条左滑露出「取消收藏 / 置顶」。
class FavoritesPage extends StatefulWidget {
  const FavoritesPage({super.key});

  @override
  State<FavoritesPage> createState() => _FavoritesPageState();
}

class _FavoritesPageState extends State<FavoritesPage> {
  FavTab _tab = FavTab.all;
  String? _tag;

  late final PageController _pages =
      PageController(initialPage: _tab.index, keepPage: true);

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _selectTab(FavTab tab, {bool animate = true}) {
    if (_tab == tab && !animate) return;
    setState(() => _tab = tab);
    if (!_pages.hasClients) return;
    final int target = tab.index;
    final int current = (_pages.page ?? target.toDouble()).round();
    if (current == target) return;
    _pages.animateToPage(target, duration: Dur.tab, curve: Curves2.tab);
  }

  /// 页内条目：先按标签过滤，再按分段语义排序。
  ///
  /// - `all`：置顶优先 + 更新时间倒序（收藏页原观感）
  /// - `recent`：纯更新时间倒序（不把置顶顶到最前）
  /// - `pinned`：只留置顶，内部按更新时间倒序
  List<PromptEntry> _itemsFor(FavTab tab, List<PromptEntry> starred) {
    final items = <PromptEntry>[
      for (final e in starred)
        if ((_tag == null || e.tags.contains(_tag)) &&
            (tab != FavTab.pinned || e.pinned))
          e,
    ];
    if (tab == FavTab.recent) {
      items.sort((PromptEntry a, PromptEntry b) =>
          b.updatedAt.compareTo(a.updatedAt));
      return items;
    }
    items.sort((PromptEntry a, PromptEntry b) {
      if (a.pinned != b.pinned) return a.pinned ? -1 : 1;
      return b.updatedAt.compareTo(a.updatedAt);
    });
    return items;
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final s = context.s;
    final l = AppL10n.of(context);
    final repo = RepoScope.of(context);

    final starred = repo.starredEntries;
    final tags = <String>[
      for (final tag in repo.allTags)
        if (starred.any((PromptEntry e) => e.tags.contains(tag))) tag,
    ];

    final pinnedCount = starred.where((PromptEntry e) => e.pinned).length;

    return Column(
      children: <Widget>[
        PageHeader(
          title: l.favoritesTitle,
          subtitle: '${starred.length} · $pinnedCount',
          accent: t.amber,
        ),
        FavSegment(
          value: _tab,
          onChanged: (FavTab k) => _selectTab(k),
          counts: <FavTab, int>{
            FavTab.all: starred.length,
            FavTab.recent: starred.length,
            FavTab.pinned: pinnedCount,
          },
        ),
        if (tags.isNotEmpty)
          Padding(
            padding: EdgeInsetsDirectional.only(top: 14 * s),
            child: TagFilterChips(
              tags: tags,
              selected: _tag,
              onSelect: (String? tag) => setState(() => _tag = tag),
            ),
          ),
        PinnedBar(
          count: pinnedCount,
          onTap: () {
            setState(() => _tag = null);
            _selectTab(FavTab.pinned);
          },
        ),
        Expanded(
          child: PageView.builder(
            controller: _pages,
            itemCount: FavTab.values.length,
            onPageChanged: (int i) {
              final FavTab next = FavTab.values[i];
              if (next != _tab) setState(() => _tab = next);
            },
            itemBuilder: (BuildContext c, int i) => _FavList(
              tab: FavTab.values[i],
              items: _itemsFor(FavTab.values[i], starred),
              emptyLabel: l.favoritesEmpty,
              onOverswipe: (int dir) {
                final int target = i + dir;
                if (target < 0 || target >= FavTab.values.length) return;
                Haptics.instance.select();
                _pages.animateToPage(target,
                    duration: Dur.tab, curve: Curves2.tab);
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _FavList extends StatelessWidget {
  const _FavList({
    required this.tab,
    required this.items,
    required this.emptyLabel,
    required this.onOverswipe,
  });

  final FavTab tab;
  final List<PromptEntry> items;
  final String emptyLabel;
  final ValueChanged<int> onOverswipe;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final s = context.s;
    final repo = RepoScope.of(context);

    if (items.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: <Widget>[
          Padding(
            padding: EdgeInsetsDirectional.symmetric(vertical: 60 * s),
            child: Column(
              children: <Widget>[
                Icon(Icons.star_border_rounded, size: 56 * s, color: t.dim2),
                SizedBox(height: 14 * s),
                Text(emptyLabel, style: AppType.sub(s, t.dim2)),
              ],
            ),
          ),
          SizedBox(height: 190 * s),
        ],
      );
    }

    return ListView.builder(
      padding: EdgeInsetsDirectional.fromSTEB(0, 16 * s, 0, 190 * s),
      physics: const AlwaysScrollableScrollPhysics(),
      itemCount: items.length,
      itemBuilder: (BuildContext c, int i) {
        final PromptEntry e = items[i];
        return SwipeActions(
          key: ValueKey<String>('fav-${tab.name}-${e.slug}'),
          onOverswipe: onOverswipe,
          actions: <SwipeActionSpec>[
            SwipeActionSpec(
              label: e.starred ? '取消收藏' : '收藏',
              icon: e.starred
                  ? Icons.star_outline_rounded
                  : Icons.star_rounded,
              color: t.rose,
              onTap: () => repo.toggleStar(e.slug),
            ),
            SwipeActionSpec(
              label: e.pinned ? '取消置顶' : '置顶',
              icon: e.pinned
                  ? Icons.push_pin_outlined
                  : Icons.push_pin_rounded,
              color: e.pinned ? t.dim : t.mint,
              onTap: () => repo.togglePin(e.slug),
            ),
          ],
          child: EntryTile(entry: e, index: i),
        );
      },
    );
  }
}
