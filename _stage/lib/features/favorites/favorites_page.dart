import 'package:material_ui/material_ui.dart';

import '../../core/theme/tokens.dart';
import '../../core/theme/typography.dart';
import '../../core/util/design_scale.dart';
import '../../data/models.dart';
import '../../data/repository.dart';
import '../../l10n/gen/app_localizations.dart';
import '../home/widgets/entry_tile.dart';
import '../shell/root_shell.dart';
import 'widgets/fav_segment.dart';

/// 收藏页（屏 03）：分段 → 标签过滤 → 置顶条 → 条目卡。
class FavoritesPage extends StatefulWidget {
  const FavoritesPage({super.key});

  @override
  State<FavoritesPage> createState() => _FavoritesPageState();
}

class _FavoritesPageState extends State<FavoritesPage> {
  FavTab _tab = FavTab.all;
  String? _tag;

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

    final items = <PromptEntry>[
      for (final e in starred)
        if ((_tag == null || e.tags.contains(_tag)) &&
            (_tab != FavTab.pinned || e.pinned))
          e,
    ]..sort((PromptEntry a, PromptEntry b) {
        if (a.pinned != b.pinned) return a.pinned ? -1 : 1;
        return b.updatedAt.compareTo(a.updatedAt);
      });

    return CustomScrollView(
      slivers: <Widget>[
        SliverToBoxAdapter(
          child: PageHeader(
            title: l.favoritesTitle,
            subtitle: '${starred.length} · $pinnedCount',
            accent: t.amber,
          ),
        ),
        SliverToBoxAdapter(
          child: FavSegment(
            value: _tab,
            onChanged: (FavTab k) => setState(() => _tab = k),
            counts: <FavTab, int>{
              FavTab.all: starred.length,
              FavTab.recent: starred.length,
              FavTab.pinned: pinnedCount,
            },
          ),
        ),
        if (tags.isNotEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsetsDirectional.only(top: 14 * s),
              child: TagFilterChips(
                tags: tags,
                selected: _tag,
                onSelect: (String? tag) => setState(() => _tag = tag),
              ),
            ),
          ),
        SliverToBoxAdapter(
          child: PinnedBar(
            count: pinnedCount,
            onTap: () => setState(() {
              _tab = FavTab.pinned;
              _tag = null;
            }),
          ),
        ),
        if (items.isEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsetsDirectional.symmetric(vertical: 60 * s),
              child: Center(
                child: Column(
                  children: <Widget>[
                    Icon(Icons.star_border_rounded, size: 56 * s, color: t.dim2),
                    SizedBox(height: 14 * s),
                    Text(l.favoritesEmpty, style: AppType.sub(s, t.dim2)),
                  ],
                ),
              ),
            ),
          )
        else
          SliverList(
            delegate: SliverChildBuilderDelegate(
              (BuildContext c, int i) => Padding(
                padding: EdgeInsetsDirectional.only(top: i == 0 ? 16 * s : 0),
                child: EntryTile(entry: items[i], index: i),
              ),
              childCount: items.length,
            ),
          ),
        SliverToBoxAdapter(child: SizedBox(height: 190 * s)),
      ],
    );
  }
}
