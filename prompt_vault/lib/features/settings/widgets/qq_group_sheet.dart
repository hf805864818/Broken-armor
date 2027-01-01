import 'package:material_ui/material_ui.dart';

import '../../../core/links.dart';
import '../../../core/motion/spring.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/theme/typography.dart';
import '../../../core/util/design_scale.dart';
import '../../../glass/glass_chip.dart';
import '../../../glass/sheet_scaffold.dart';
import '../../../l10n/gen/app_localizations.dart';

/// 打开交流群弹层（屏 04 · community）。群号只从 links.dart 取。
Future<void> showQqGroupSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (BuildContext ctx) => const QqGroupSheet(),
  );
}

class QqGroupSheet extends StatefulWidget {
  const QqGroupSheet({super.key});

  @override
  State<QqGroupSheet> createState() => _QqGroupSheetState();
}

class _QqGroupSheetState extends State<QqGroupSheet> {
  String? _copied;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final s = context.s;
    final l = AppL10n.of(context);

    return DraggableScrollableSheet(
      initialChildSize: 0.62,
      minChildSize: 0.40,
      maxChildSize: 0.90,
      expand: false,
      builder: (BuildContext ctx, ScrollController scroll) {
        return SheetScaffold(
          title: l.communityJoinGroups,
          subtitle: l.communityQqTapHint,
          controller: scroll,
          footer: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              GlassChip(
                label: l.communityQqSheetNotice,
                icon: Icons.lock_outline_rounded,
                color: t.mint,
                height: 40 * s,
              ),
              SizedBox(height: 10 * s),
              Text(
                l.communityQqFootnote,
                textAlign: TextAlign.center,
                style: AppType.note(s, t.dim2),
              ),
            ],
          ),
          child: qqGroups.isEmpty
              ? Padding(
                  padding: EdgeInsetsDirectional.symmetric(vertical: 40 * s),
                  child: Center(
                    child: Text(l.communityQqEmpty, style: AppType.sub(s, t.dim)),
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    for (final QqGroup g in qqGroups)
                      QqGroupCard(
                        group: g,
                        copied: _copied == g.number,
                        onCopy: () {
                          copyWithFeedback(
                            context,
                            text: g.number,
                            onState: (bool on) {
                              if (!mounted) return;
                              setState(() => _copied = on ? g.number : null);
                            },
                          );
                        },
                      ),
                  ],
                ),
        );
      },
    );
  }
}

/// 单个群卡：圆角方块徽标 + 群名 / 群号（等宽 LTR）/ 提示 + 复制态。
class QqGroupCard extends StatelessWidget {
  const QqGroupCard({
    super.key,
    required this.group,
    required this.copied,
    required this.onCopy,
  });

  final QqGroup group;
  final bool copied;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final s = context.s;
    final l = AppL10n.of(context);

    return Padding(
      padding: EdgeInsetsDirectional.only(bottom: 10 * s),
      child: GestureDetector(
        onTap: onCopy,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: Dur.capsule,
          curve: Curves2.tab,
          height: 128 * s,
          decoration: BoxDecoration(
            color: t.glassTint,
            borderRadius: BorderRadius.circular(R.card * s),
            border: Border.all(
              color: copied
                  ? t.mint.withValues(alpha: 0.6)
                  : t.line.withValues(alpha: 0.45),
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(R.card * s),
            child: Row(
              children: <Widget>[
                // 复制态左侧竖条（mint）
                AnimatedContainer(
                  duration: Dur.highlight,
                  width: 3 * s,
                  height: 128 * s,
                  color: copied ? t.mint : Colors.transparent,
                ),
                SizedBox(width: 16 * s),
                QqBubbleBadge(size: 56 * s, active: copied),
                SizedBox(width: 16 * s),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        group.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppType.cardTitle(s, t.ink),
                      ),
                      SizedBox(height: 4 * s),
                      Row(
                        children: <Widget>[
                          Directionality(
                            textDirection: TextDirection.ltr,
                            child: Text(
                              group.number,
                              style: AppType.mono(s, t.inkSoft)
                                  .copyWith(fontSize: 29 * s, letterSpacing: 1.2),
                            ),
                          ),
                          SizedBox(width: 10 * s),
                          CopiedPill(
                            show: copied,
                            label: l.communityQqCopied,
                            color: t.mint,
                          ),
                        ],
                      ),
                      SizedBox(height: 2 * s),
                      Text(
                        copied ? l.communityQqCopied : l.communityQqTapHint,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppType.note(s, copied ? t.mint : t.dim2),
                      ),
                    ],
                  ),
                ),
                SizedBox(width: 12 * s),
                Icon(
                  copied
                      ? Icons.check_circle_rounded
                      : Icons.content_copy_rounded,
                  size: 22 * s,
                  color: copied ? t.mint : t.dim2,
                ),
                SizedBox(width: 16 * s),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 群徽标：圆角方块 + 气泡图标。
class QqBubbleBadge extends StatelessWidget {
  const QqBubbleBadge({super.key, this.size = 56, this.active = false});

  final double size;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final accent = active ? t.mint : t.violet;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.32),
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: <Color>[
            accent.withValues(alpha: t.isDark ? 0.26 : 0.18),
            accent.withValues(alpha: 0.06),
          ],
        ),
        border: Border.all(color: accent.withValues(alpha: 0.4)),
      ),
      child: Center(
        child: Icon(Icons.forum_rounded, size: size * 0.46, color: accent),
      ),
    );
  }
}
