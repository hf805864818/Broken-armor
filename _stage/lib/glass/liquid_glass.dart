import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../core/theme/tokens.dart';

/// 液态玻璃（v1.7）—— 与「磨砂」的区别不在透明度，而在**折射**：
///
/// 1. 低模糊（sigma ≈ 7）：磨砂用的是 14+，背景色块被抹平成一片灰白，这就是
///    v1.6 底栏「像磨砂不是液态」的根因；
/// 2. 背景提饱和 / 微提亮（`ColorFilter.matrix`）再模糊：透出来的是**活的**颜色，
///    底下的极光斑、卡片、文字边缘会留下彩色折射，而不是统一压灰；
/// 3. 双镜面：上缘一条渐隐扫光亮线 + 左上角径向镜面斑（`_LiquidPainter`），
///    液态玻璃的「厚」来自这条上缘高光，厚度感来自底部内阴影；
/// 4. 缓慢斜向扫光 sheen（周期 6.2s）：静止时也有流动感，这是液态和磨砂最直观的差别；
/// 5. 外缘 1.5px 亮边随对角方向衰减，底部叠一层环境柔光（`liquidGlow`）。
///
/// 低端机 / 关闭动画 / `enableBlur: false` 时退化：不做 BackdropFilter，只留
/// 半透明渐变 + 亮边 + 高光，观感仍是玻璃，不会掉帧。
class LiquidGlass extends StatefulWidget {
  const LiquidGlass({
    super.key,
    required this.child,
    this.radius = 48,
    this.padding,
    this.tint,
    this.glow,
    this.rim,
    this.enableBlur = true,
    this.sheen = true,
    this.onTap,
    this.onLongPress,
    this.alignment = AlignmentDirectional.center,
  });

  final Widget child;
  final double radius;
  final EdgeInsetsGeometry? padding;

  /// 玻璃膜本体；默认取 `context.tokens.liquidTint`。
  final Color? tint;

  /// 底部环境柔光；默认取 `context.tokens.liquidGlow`。
  final Color? glow;

  /// 外缘亮边；默认取 `context.tokens.liquidRim`。
  final Color? rim;

  final bool enableBlur;
  final bool sheen;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final AlignmentGeometry alignment;

  @override
  State<LiquidGlass> createState() => _LiquidGlassState();
}

class _LiquidGlassState extends State<LiquidGlass> with SingleTickerProviderStateMixin {
  late final AnimationController _sheen = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 6200),
  );

  @override
  void initState() {
    super.initState();
    _syncSheen();
  }

  @override
  void didUpdateWidget(covariant LiquidGlass old) {
    super.didUpdateWidget(old);
    if (old.sheen != widget.sheen) _syncSheen();
  }

  void _syncSheen() {
    if (widget.sheen) {
      if (!_sheen.isAnimating) _sheen.repeat();
    } else {
      _sheen.stop();
      _sheen.value = 0;
    }
  }

  @override
  void dispose() {
    _sheen.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final bool still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final Color tint = widget.tint ?? t.liquidTint;
    final Color glow = widget.glow ?? t.liquidGlow;
    final Color rim = widget.rim ?? t.liquidRim;
    final BorderRadius radius = BorderRadius.circular(widget.radius);

    final ui.ImageFilter? filter = widget.enableBlur
        ? ui.ImageFilter.compose(
            outer: ui.ImageFilter.blur(
              sigmaX: Blur.liquid,
              sigmaY: Blur.liquid,
              tileMode: TileMode.decal,
            ),
            inner: ui.ColorFilter.matrix(_vividMatrix(t.isDark)),
          )
        : null;

    Widget glass = ClipRRect(
      borderRadius: radius,
      child: Stack(
        fit: StackFit.passthrough,
        children: <Widget>[
          if (filter != null)
            Positioned.fill(
              child: BackdropFilter(
                filter: filter,
                child: const ColoredBox(color: Color(0x00000000)),
              ),
            ),
          Positioned.fill(child: ColoredBox(color: tint)),
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _sheen,
                builder: (BuildContext ctx, Widget? _) => CustomPaint(
                  painter: _LiquidPainter(
                    rim: rim,
                    specTop: t.liquidSpecTop,
                    inner: t.liquidInner,
                    sheen: t.liquidSheen,
                    // still（系统开了「减弱动态效果」）时把扫光钉在静止角度。
                    phase: widget.sheen && !still ? _sheen.value : 0.34,
                    liveSheen: widget.sheen && !still,
                    radius: widget.radius,
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: widget.padding ?? EdgeInsets.zero,
            child: Align(alignment: widget.alignment, child: widget.child),
          ),
        ],
      ),
    );

    if (widget.onTap != null || widget.onLongPress != null) {
      glass = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        onLongPress: widget.onLongPress,
        child: glass,
      );
    }

    return Stack(
      clipBehavior: Clip.none,
      children: <Widget>[
        // 环境柔光 + 外投影：垫在玻璃下面，向上散出一点点薄荷光。
        Positioned.fill(
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: radius,
                boxShadow: <BoxShadow>[
                  ...t.shadow,
                  BoxShadow(
                    color: glow,
                    blurRadius: Blur.orb,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
            ),
          ),
        ),
        glass,
      ],
    );
  }
}

/// 3×3 饱和矩阵 + 微提亮：把背景从「灰白糊」拉回「有颜色的液体」。
///
/// 数值经验：dark 主题饱和 1.55 / 提亮 +9；light 主题饱和 1.35 / 提亮 +4
/// （浅色背景本身亮，再提亮就过曝，底栏会变白瓷砖）。
List<double> _vividMatrix(bool isDark) {
  const double lumR = 0.213;
  const double lumG = 0.715;
  const double lumB = 0.072;
  final double sat = isDark ? 1.55 : 1.35;
  final double lift = isDark ? 9.0 : 4.0;
  final double inv = 1 - sat;
  return <double>[
    inv * lumR + sat, inv * lumG, inv * lumB, 0, lift, //
    inv * lumR, inv * lumG + sat, inv * lumB, 0, lift, //
    inv * lumR, inv * lumG, inv * lumB + sat, 0, lift, //
    0, 0, 0, 1, 0, //
  ];
}

/// 上缘扫光、左上镜面斑、底部内阴影、斜向 sheen、外缘亮边。
class _LiquidPainter extends CustomPainter {
  const _LiquidPainter({
    required this.rim,
    required this.specTop,
    required this.inner,
    required this.sheen,
    required this.phase,
    required this.liveSheen,
    required this.radius,
  });

  final Color rim;
  final Color specTop;
  final Color inner;
  final Color sheen;
  final double phase;
  final bool liveSheen;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final Rect rect = Offset.zero & size;
    final RRect rrect = RRect.fromRectAndRadius(
      rect,
      Radius.circular(math.min(radius, size.shortestSide / 2)),
    );

    canvas.save();
    canvas.clipRRect(rrect);

    // ① 底部内阴影：越靠下越暗，给出「玻璃有厚度」的错觉。
    canvas.drawRect(
      rect,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(0, size.height * 0.52),
          Offset(0, size.height),
          <Color>[inner.withValues(alpha: 0), inner],
        ),
    );

    // ② 左上径向镜面斑：光源在左上，这块是液态玻璃最像「水」的地方。
    canvas.drawRect(
      rect,
      Paint()
        ..shader = ui.Gradient.radial(
          Offset(size.width * 0.20, -size.height * 0.18),
          size.width * 0.62,
          <Color>[
            specTop.withValues(alpha: specTop.a * 0.42),
            specTop.withValues(alpha: 0),
          ],
        ),
    );

    // ③ 缓慢斜向扫光：一条 45° 的柔亮带，从左穿到右，6.2s 一轮。
    final double travel = size.width * 1.9;
    final double x = -size.width * 0.55 + travel * phase;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(x, size.height),
          Offset(x + size.width * 0.42, 0),
          <Color>[
            sheen.withValues(alpha: 0),
            sheen,
            sheen.withValues(alpha: 0),
          ],
          <double>[0, 0.5, 1],
        ),
    );

    canvas.restore();

    // ④ 上缘扫光亮线：只在顶部 1.6px，两端渐隐，中间最亮。
    final double inset = math.min(radius, size.width * 0.28);
    canvas.drawLine(
      Offset(inset * 0.75, 0.9),
      Offset(size.width - inset * 0.75, 0.9),
      Paint()
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round
        ..shader = ui.Gradient.linear(
          const Offset(0, 0),
          Offset(size.width, 0),
          <Color>[
            specTop.withValues(alpha: 0),
            specTop,
            specTop.withValues(alpha: 0),
          ],
          <double>[0, 0.45, 1],
        ),
    );

    // ⑤ 外缘亮边：左上亮 → 右下暗，模拟折射率差。
    canvas.drawRRect(
      rrect.deflate(0.8),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..shader = ui.Gradient.linear(
          rect.topLeft,
          rect.bottomRight,
          <Color>[
            rim,
            rim.withValues(alpha: rim.a * 0.22),
            rim.withValues(alpha: rim.a * 0.62),
          ],
          <double>[0, 0.62, 1],
        ),
    );
  }

  @override
  bool shouldRepaint(_LiquidPainter old) =>
      old.phase != phase ||
      old.liveSheen != liveSheen ||
      old.rim != rim ||
      old.specTop != specTop ||
      old.inner != inner ||
      old.sheen != sheen ||
      old.radius != radius;
}
