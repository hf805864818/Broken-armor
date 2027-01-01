import 'package:material_ui/material_ui.dart';

import '../../../core/theme/tokens.dart';
import '../../../core/theme/typography.dart';
import '../../../core/util/design_scale.dart';
import '../../../data/models.dart';
import '../../../glass/glass_surface.dart';
import '../../../l10n/gen/app_localizations.dart';

/// 频道横滑条：未读角标走 rose（§14.1 屏 02）。
class SourceChipBar extends StatelessWidget {
  const SourceChipBar({
    super.key,
    required this.channels,
    required this.selected,
    required this.onSelect,
  });

  final List<NewsChannel> channels;
  final String selected;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final s = context.s;

    return SizedBox(
      height: 44 * s,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        padding: EdgeInsetsDirectional.fromSTEB(40 * s, 0, 40 * s, 0),
        itemCount: channels.length,
        separatorBuilder: (BuildContext c, int i) => SizedBox(width: 10 * s),
        itemBuilder: (BuildContext c, int i) {
          final ch = channels[i];
          final on = ch.id == selected;
          final accent = on ? t.mint : t.dim;
          return GestureDetector(
            onTap: () => onSelect(ch.id),
            behavior: HitTestBehavior.opaque,
            child: Container(
              height: 44 * s,
              padding: EdgeInsetsDirectional.symmetric(horizontal: 16 * s),
              decoration: BoxDecoration(
                color: on
                    ? t.mint.withValues(alpha: t.isDark ? 0.14 : 0.12)
                    : t.glassTint,
                borderRadius: BorderRadius.circular(R.pill * s),
                border: Border.all(
                  color: on
                      ? t.mint.withValues(alpha: 0.55)
                      : t.line.withValues(alpha: 0.7),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(ch.name, style: AppType.tag(s, accent)),
                  if (ch.unread > 0) ...<Widget>[
                    SizedBox(width: 7 * s),
                    Container(
                      padding: EdgeInsetsDirectional.symmetric(
                        horizontal: 6 * s,
                        vertical: 1 * s,
                      ),
                      decoration: BoxDecoration(
                        color: t.rose.withValues(alpha: 0.22),
                        borderRadius: BorderRadius.circular(R.pill * s),
                      ),
                      child: Text(
                        '${ch.unread}',
                        style: AppType.monoSmall(s, t.rose)
                            .copyWith(fontSize: 13 * s, height: 1.3),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// 离线提示条（amber，不可点）。
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final s = context.s;
    final l = AppL10n.of(context);

    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(40 * s, 16 * s, 40 * s, 0),
      child: Container(
        padding: EdgeInsetsDirectional.symmetric(horizontal: 16 * s, vertical: 12 * s),
        decoration: BoxDecoration(
          color: t.amber.withValues(alpha: t.isDark ? 0.10 : 0.12),
          borderRadius: BorderRadius.circular(R.tile * s),
          border: Border.all(color: t.amber.withValues(alpha: 0.28)),
        ),
        child: Row(
          children: <Widget>[
            Icon(Icons.cloud_off_rounded, size: 20 * s, color: t.amber),
            SizedBox(width: 10 * s),
            Expanded(
              child: Text(l.newsOffline, style: AppType.note(s, t.amber)),
            ),
          ],
        ),
      ),
    );
  }
}

/// 泛用玻璃条（供 news 页做分组标题/说明用）。
class NewsNote extends StatelessWidget {
  const NewsNote({super.key, required this.text, this.icon});

  final String text;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final s = context.s;

    return GlassSurface(
      radius: R.tile * s,
      enableBlur: false,
      padding: EdgeInsetsDirectional.symmetric(horizontal: 14 * s, vertical: 10 * s),
      child: Row(
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(icon, size: 16 * s, color: t.dim2),
            SizedBox(width: 8 * s),
          ],
          Expanded(child: Text(text, style: AppType.note(s, t.dim2))),
        ],
      ),
    );
  }
}
