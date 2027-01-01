import 'package:material_ui/material_ui.dart';

import '../../../core/theme/tokens.dart';
import '../../../core/util/design_scale.dart';
import '../../../glass/glass_chip.dart';
import '../../../glass/glass_surface.dart';
import '../../../l10n/gen/app_localizations.dart';

/// 详情页底部操作条：收藏 / 版本 / 主按钮复制（§14.1 屏 06）。
class BottomActions extends StatelessWidget {
  const BottomActions({
    super.key,
    required this.starred,
    required this.hasVersions,
    required this.canCompare,
    required this.primaryLabel,
    required this.onStar,
    required this.onVersions,
    required this.onPrimary,
  });

  final bool starred;
  final bool hasVersions;
  final bool canCompare;
  final String primaryLabel;
  final VoidCallback onStar;
  final VoidCallback onVersions;
  final VoidCallback onPrimary;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final s = context.s;
    final l = AppL10n.of(context);
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(40 * s, 0, 40 * s, bottomInset + 18 * s),
      child: GlassSurface(
        radius: R.pill * s,
        blur: Blur.dock,
        tint: t.glassTintDock,
        borderColor: t.border,
        highlightSide: GlassHighlight.top,
        shadows: t.shadow,
        padding: EdgeInsets.all(8 * s),
        child: Row(
          children: <Widget>[
            GlassIconButton(
              icon: starred ? Icons.star_rounded : Icons.star_border_rounded,
              size: 52 * s,
              color: starred ? t.amber : t.dim2,
              onTap: onStar,
            ),
            SizedBox(width: 6 * s),
            GlassIconButton(
              icon: Icons.difference_rounded,
              size: 52 * s,
              color: hasVersions && canCompare ? t.violet : t.dim2,
              onTap: hasVersions && canCompare ? onVersions : null,
            ),
            SizedBox(width: 10 * s),
            Expanded(
              child: FilledMintButton(
                label: primaryLabel.isEmpty ? l.detailCopy : primaryLabel,
                icon: Icons.content_copy_rounded,
                height: 56 * s,
                onTap: onPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
