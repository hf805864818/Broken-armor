import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../core/theme/tokens.dart';

/// 高光走向（§14.2）。`start` 随 Directionality 走 RTL。
enum GlassHighlight { none, topLeft, top, start }

/// 玻璃反光层：沿边 1.2px 渐变白线，向内衰减（§7.3 线性近似）。
class _HighlightOverlay extends StatelessWidget {
  const _HighlightOverlay({required this.side, required this.color, required this.child});

  final GlassHighlight side;
  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (side == GlassHighlight.none) return child;
    // 用 foregroundPainter 覆盖高光，而不是 Stack：Stack 全子项为 Positioned
    // 时必须拿到有界约束，一旦落在 SliverToBoxAdapter → Column 这类竖向无界
    // 上下文就触发 "A Stack requires bounded constraints"。
    // CustomPaint 直接以 child 尺寸为准，无界高度下也安全。
    final bool rtl = Directionality.of(context) == TextDirection.rtl;
    return CustomPaint(
      foregroundPainter: _HighlightPainter(side: side, color: color, rtl: rtl),
      child: child,
    );
  }
}

/// 高光绘制：全部落在 child 的边界盒内，精度与 §7.3 的线性近似一致。
class _HighlightPainter extends CustomPainter {
  const _HighlightPainter({
    required this.side,
    required this.color,
    required this.rtl,
  });

  final GlassHighlight side;
  final Color color;
  final bool rtl;

  static const double _line = 1.2;
  static const double _bar = 3;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty || side == GlassHighlight.none) return;
    final paint = Paint();
    final clear = color.withValues(alpha: 0);

    switch (side) {
      case GlassHighlight.none:
        return;
      case GlassHighlight.top:
        final Rect r = Rect.fromLTWH(0, 0, size.width, _line);
        paint.shader = LinearGradient(
          colors: <Color>[clear, color, clear],
        ).createShader(r);
        canvas.drawRect(r, paint);
      case GlassHighlight.start:
        final Rect r = rtl
            ? Rect.fromLTWH(size.width - _bar, 0, _bar, size.height)
            : Rect.fromLTWH(0, 0, _bar, size.height);
        paint.shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[color, clear],
        ).createShader(r);
        canvas.drawRect(r, paint);
      case GlassHighlight.topLeft:
        final double len = size.width * 0.66;
        final Rect r = rtl
            ? Rect.fromLTWH(size.width - len, 0, len, _line)
            : Rect.fromLTWH(0, 0, len, _line);
        // 方向用 AlignmentDirectional 解析，避免出现字面 centerLeft / centerRight。
        final TextDirection dir = rtl ? TextDirection.rtl : TextDirection.ltr;
        paint.shader = LinearGradient(
          begin: AlignmentDirectional.centerStart.resolve(dir),
          end: AlignmentDirectional.centerEnd.resolve(dir),
          colors: <Color>[color, clear],
        ).createShader(r);
        canvas.drawRect(r, paint);
    }
  }

  @override
  bool shouldRepaint(_HighlightPainter old) =>
      old.side != side || old.color != color || old.rtl != rtl;
}

/// 玻璃基座：ClipRRect + BackdropFilter + 描边 + 阴影 + 高光。
class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.child,
    this.radius = R.card,
    this.padding = EdgeInsets.zero,
    this.tint,
    this.borderColor,
    this.borderWidth = 1,
    this.blur = Blur.card,
    this.highlightSide = GlassHighlight.topLeft,
    this.onTap,
    this.onLongPress,
    this.gradient,
    this.shadows,
    this.enableBlur = true,
    this.alignment,
  });

  final Widget child;
  final double radius;
  final EdgeInsetsGeometry padding;
  final Color? tint;
  final Color? borderColor;
  final double borderWidth;
  final double blur;
  final GlassHighlight highlightSide;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final Gradient? gradient;
  final List<BoxShadow>? shadows;
  final bool enableBlur;
  final AlignmentGeometry? alignment;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final br = BorderRadius.circular(radius);

    final decorated = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: br,
        color: gradient == null ? (tint ?? t.glassTint) : null,
        gradient: gradient,
        border: Border.all(
          color: borderColor ?? t.border,
          width: borderWidth,
        ),
        boxShadow: shadows ?? t.shadow,
      ),
      child: Padding(padding: padding, child: child),
    );

    Widget blurred = decorated;
    if (enableBlur && blur > 0) {
      blurred = ClipRRect(
        borderRadius: br,
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: decorated,
        ),
      );
    } else {
      blurred = ClipRRect(borderRadius: br, child: decorated);
    }

    final body = _HighlightOverlay(
      side: highlightSide,
      color: t.spec,
      child: blurred,
    );

    if (onTap == null && onLongPress == null) return body;
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        borderRadius: br,
        onTap: onTap,
        onLongPress: onLongPress,
        child: body,
      ),
    );
  }
}

/// 纯描边容器（无模糊），用于低层嵌套避免 BackdropFilter 叠加。
class GlassOutline extends StatelessWidget {
  const GlassOutline({
    super.key,
    required this.child,
    this.radius = R.tile,
    this.padding = EdgeInsets.zero,
    this.color,
    this.fill,
  });

  final Widget child;
  final double radius;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final Color? fill;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        color: fill,
        border: Border.all(color: color ?? t.line.withValues(alpha: 0.7)),
      ),
      child: child,
    );
  }
}
