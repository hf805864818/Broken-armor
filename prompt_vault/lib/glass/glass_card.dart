import 'package:material_ui/material_ui.dart';

import '../core/theme/tokens.dart';
import 'glass_surface.dart';

/// 标准玻璃卡片：r26 / padding 20 / topLeft 高光（§14.2）。
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.radius = R.card,
    this.borderColor,
    this.highlightSide = GlassHighlight.topLeft,
    this.onTap,
    this.onLongPress,
    this.gradient,
    this.tint,
    this.blur,
    this.enableBlur = true,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? borderColor;
  final GlassHighlight highlightSide;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final Gradient? gradient;
  final Color? tint;
  final double? blur;
  final bool enableBlur;

  @override
  Widget build(BuildContext context) {
    return GlassSurface(
      radius: radius,
      padding: padding,
      borderColor: borderColor ?? (context.tokens.border),
      highlightSide: highlightSide,
      onTap: onTap,
      onLongPress: onLongPress,
      gradient: gradient,
      tint: tint,
      blur: blur ?? Blur.card,
      enableBlur: enableBlur,
      child: child,
    );
  }
}

/// 50×50 渐变图标块（新闻频道、设置分组用）。
class GlassBadge extends StatelessWidget {
  const GlassBadge({
    super.key,
    required this.icon,
    required this.color,
    this.size = 50,
  });

  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.32),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            color.withValues(alpha: 0.30),
            color.withValues(alpha: 0.10),
          ],
        ),
        border: Border.all(color: color.withValues(alpha: 0.42)),
      ),
      child: Icon(icon, size: size * 0.46, color: color),
    );
  }
}
