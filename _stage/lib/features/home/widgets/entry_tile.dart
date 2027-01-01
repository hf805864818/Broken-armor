import 'package:material_ui/material_ui.dart';

import '../../../core/motion/spring.dart';
import '../../../core/router.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/theme/typography.dart';
import '../../../core/util/design_scale.dart';
import '../../../data/models.dart';
import '../../../data/repository.dart';
import '../../../glass/glass_card.dart';
import 'provider_chip_row.dart';

/// 条目卡：标题 / 摘要两行 / 提供方 + 标签 / 收藏星（§14.1 屏 01·03）。
class EntryTile extends StatelessWidget {
  const EntryTile({
    super.key,
    required this.entry,
    this.index = 0,
    this.showStar = true,
    this.onTap,
  });

  final PromptEntry entry;
  final int index;
  final bool showStar;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final s = context.s;
    final repo = RepoScope.of(context);

    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(40 * s, 0, 40 * s, 12 * s),
      child: GlassCard(
        radius: R.card * s,
        padding: EdgeInsets.all(20 * s),
        onTap: onTap ?? () => AppRouter.openEntry(context, entry.slug),
        onLongPress: () => repo.toggleStar(entry.slug),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: Text(
                    entry.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppType.cardTitle(s, t.ink),
                  ),
                ),
                if (showStar) ...<Widget>[
                  SizedBox(width: 8 * s),
                  _StarButton(
                    on: entry.starred,
                    onTap: () => repo.toggleStar(entry.slug),
                  ),
                ],
              ],
            ),
            SizedBox(height: 8 * s),
            Text(
              entry.summary,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppType.sub(s, t.dim),
            ),
            SizedBox(height: 14 * s),
            Row(
              children: <Widget>[
                MiniPill(label: entry.provider, color: t.mint),
                SizedBox(width: 8 * s),
                Expanded(
                  child: ClipRect(
                    child: Row(
                      children: <Widget>[
                        for (final tag in entry.tags.take(2)) ...<Widget>[
                          MiniPill(label: tag, color: t.dim2),
                          SizedBox(width: 8 * s),
                        ],
                      ],
                    ),
                  ),
                ),
                if (entry.vars.isNotEmpty)
                  MiniPill(label: '{{ }}', color: t.violet, mono: true),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StarButton extends StatelessWidget {
  const _StarButton({required this.on, required this.onTap});

  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final s = context.s;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: Dur.highlight,
        curve: Curves2.tab,
        width: 44 * s,
        height: 44 * s,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: on ? t.amber.withValues(alpha: t.isDark ? 0.16 : 0.12) : Colors.transparent,
        ),
        child: Icon(
          on ? Icons.star_rounded : Icons.star_border_rounded,
          size: 26 * s,
          color: on ? t.amber : t.dim2,
        ),
      ),
    );
  }
}
