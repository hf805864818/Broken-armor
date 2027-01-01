import 'package:material_ui/material_ui.dart';

import '../../../core/theme/tokens.dart';
import '../../../core/theme/typography.dart';
import '../../../core/util/design_scale.dart';
import '../../../glass/glass_chip.dart';
import '../../../l10n/gen/app_localizations.dart';

enum FavTab { all, recent, pinned }

/// 收藏页分段：全部 / 最近 / 置顶（§14.1 屏 03）。
class FavSegment extends StatelessWidget {
  const FavSegment({
    super.key,
    required this.value,
    required this.onChanged,
    this.counts = const <FavTab, int>{},
  });

  final FavTab value;
  final ValueChanged<FavTab> onChanged;
  final Map<FavTab, int> counts;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final s = context.s;
    final l = AppL10n.of(context);

    String label(FavTab k) => switch (k) {
          FavTab.all => l.favoritesAll,
          FavTab.recent => l.favoritesRecent,
          FavTab.pinned => l.favoritesPinned,
        };

    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(26 * s, 4 * s, 26 * s, 0),
      child: GlassSeg<FavTab>(
        height: 50 * s,
        accent: t.mint,
        value: value,
        onChanged: onChanged,
        items: <GlassSegItem<FavTab>>[
          for (final k in FavTab.values)
            GlassSegItem<FavTab>(
              value: k,
              label: counts[k] == null ? label(k) : '${label(k)} ${counts[k]}',
            ),
        ],
      ),
    );
  }
}

/// 标签过滤胶囊：violet 主题（§14.1 屏 03）。
class TagFilterChips extends StatelessWidget {
  const TagFilterChips({
    super.key,
    required this.tags,
    required this.selected,
    required this.onSelect,
  });

  final List<String> tags;
  final String? selected;
  final ValueChanged<String?> onSelect;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final s = context.s;
    final l = AppL10n.of(context);

    return SizedBox(
      height: 40 * s,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        padding: EdgeInsetsDirectional.fromSTEB(26 * s, 0, 26 * s, 0),
        itemCount: tags.length + 1,
        separatorBuilder: (BuildContext c, int i) => SizedBox(width: 8 * s),
        itemBuilder: (BuildContext c, int i) {
          final isAll = i == 0;
          final tag = isAll ? null : tags[i - 1];
          final on = selected == tag;
          final color = on ? t.violet : t.dim;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => onSelect(tag),
            child: Container(
              height: 40 * s,
              padding: EdgeInsetsDirectional.symmetric(horizontal: 14 * s),
              decoration: BoxDecoration(
                color: on
                    ? t.violet.withValues(alpha: t.isDark ? 0.16 : 0.12)
                    : t.glassTint,
                borderRadius: BorderRadius.circular(R.pill * s),
                border: Border.all(
                  color: on
                      ? t.violet.withValues(alpha: 0.5)
                      : t.line.withValues(alpha: 0.65),
                ),
              ),
              child: Center(
                child: Text(
                  isAll ? l.favoritesTags : tag!,
                  style: AppType.note(s, color).copyWith(
                    fontSize: 16 * s,
                    fontWeight: on ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// 置顶条：amber，点按清空过滤（§14.1 屏 03）。
class PinnedBar extends StatelessWidget {
  const PinnedBar({
    super.key,
    required this.count,
    this.onTap,
  });

  final int count;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final s = context.s;
    final l = AppL10n.of(context);

    if (count <= 0) return SizedBox(height: 8 * s);

    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(40 * s, 14 * s, 40 * s, 0),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          padding: EdgeInsetsDirectional.symmetric(horizontal: 14 * s, vertical: 10 * s),
          decoration: BoxDecoration(
            color: t.amber.withValues(alpha: t.isDark ? 0.10 : 0.12),
            borderRadius: BorderRadius.circular(R.tile * s),
            border: Border.all(color: t.amber.withValues(alpha: 0.26)),
          ),
          child: Row(
            children: <Widget>[
              Icon(Icons.push_pin_rounded, size: 16 * s, color: t.amber),
              SizedBox(width: 8 * s),
              Text(l.homeSectionPinned, style: AppType.note(s, t.amber)),
              const Spacer(),
              Text('$count', style: AppType.monoSmall(s, t.amber)),
            ],
          ),
        ),
      ),
    );
  }
}
