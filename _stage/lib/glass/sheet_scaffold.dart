import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../core/theme/tokens.dart';
import '../core/theme/typography.dart';

/// 极光背景：深色三斑 / 浅色四斑（§7.4）。seed 决定斑位相位。
class AuroraBackdrop extends StatelessWidget {
  const AuroraBackdrop({
    super.key,
    required this.child,
    this.seed = 7,
    this.intensity = 1.0,
  });

  final Widget child;
  final int seed;
  final double intensity;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    // 相位抖动：seed 只做位移，不做随机色
    final jitter = ((seed % 5) - 2) / 22.0;

    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        ColoredBox(color: t.bg),
        IgnorePointer(
          child: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              _Blob(
                color: t.glowMint,
                alignment: Alignment(-0.95 + jitter, -0.98),
                size: 520,
                opacity: intensity,
              ),
              _Blob(
                color: t.glowViolet,
                alignment: Alignment(0.98, -0.62 - jitter),
                size: 470,
                opacity: intensity,
              ),
              _Blob(
                color: t.glowAmber,
                alignment: Alignment(-0.86, 0.72 + jitter),
                size: 380,
                opacity: intensity * 0.9,
              ),
              if (!t.isDark)
                _Blob(
                  color: t.glowAzure,
                  alignment: const Alignment(0.92, 0.94),
                  size: 420,
                  opacity: intensity,
                ),
              // 顶部下压暗角，保证首屏标题对比度
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: <Color>[
                      t.bg.withValues(alpha: t.isDark ? 0.18 : 0.0),
                      t.bg.withValues(alpha: 0.0),
                      t.bg.withValues(alpha: t.isDark ? 0.62 : 0.30),
                    ],
                    stops: const <double>[0, 0.42, 1],
                  ),
                ),
              ),
            ],
          ),
        ),
        child,
      ],
    );
  }
}

class _Blob extends StatelessWidget {
  const _Blob({
    required this.color,
    required this.alignment,
    required this.size,
    required this.opacity,
  });

  final Color color;
  final Alignment alignment;
  final double size;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: alignment,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: <Color>[
              color.withValues(alpha: color.a * opacity),
              color.withValues(alpha: 0),
            ],
            stops: const <double>[0, 1],
          ),
        ),
      ),
    );
  }
}

/// 底部渐隐（160px），列表滑到底时的压暗层。
class BottomFade extends StatelessWidget {
  const BottomFade({
    super.key,
    this.height = 160,
    this.color,
  });

  final double height;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return IgnorePointer(
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Container(
          height: height,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: <Color>[
                t.bg.withValues(alpha: 0),
                t.bg.withValues(alpha: 0.72),
                (color ?? t.bg),
              ],
              stops: const <double>[0, 0.58, 1],
            ),
          ),
        ),
      ),
    );
  }
}

/// 搜索 / 弹层的模糊遮罩背景（σ18 + dim .36，§14.1 屏 05）。
class BlurredBackdrop extends StatelessWidget {
  const BlurredBackdrop({
    super.key,
    required this.child,
    this.sigma = 18,
    this.dim = 0.36,
    this.onTap,
  });

  final Widget child;
  final double sigma;
  final double dim;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: BackdropFilter(
            filter: ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
            child: ColoredBox(color: t.bg.withValues(alpha: dim)),
          ),
        ),
        child,
      ],
    );
  }
}

/// 弹层顶部抓手。
class SheetGrabber extends StatelessWidget {
  const SheetGrabber({super.key, this.width = 62, this.height = 5});

  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Center(
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: t.dim2.withValues(alpha: 0.65),
          borderRadius: BorderRadius.circular(height),
        ),
      ),
    );
  }
}

/// 弹层骨架：顶圆角 44 + grabber + 标题/副行 + 滚动区 + footer（§14.2）。
class SheetScaffold extends StatelessWidget {
  const SheetScaffold({
    super.key,
    required this.title,
    this.subtitle,
    required this.child,
    this.footer,
    this.controller,
    this.padding = const EdgeInsetsDirectional.fromSTEB(22, 0, 22, 0),
    this.titleTrailing,
    this.maxHeightFactor = 0.95,
  });

  final String title;
  final String? subtitle;
  final Widget child;
  final Widget? footer;
  final ScrollController? controller;
  final EdgeInsetsGeometry padding;
  final Widget? titleTrailing;
  final double maxHeightFactor;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final s = MediaQuery.sizeOf(context).width / 900.0;
    return ClipRRect(
      borderRadius: const BorderRadiusDirectional.vertical(top: Radius.circular(R.sheet)),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: Blur.sheet, sigmaY: Blur.sheet),
        child: Container(
          decoration: BoxDecoration(
            color: t.isDark
                ? t.bgSoft.withValues(alpha: 0.82)
                : t.bgSoft.withValues(alpha: 0.94),
            borderRadius: const BorderRadiusDirectional.vertical(top: Radius.circular(R.sheet)),
            border: Border.all(color: t.border),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              SizedBox(height: 12 * s),
              SheetGrabber(width: 62 * s, height: 5 * s),
              SizedBox(height: 18 * s),
              Padding(
                padding: padding,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppType.h2(s, t.ink),
                          ),
                          if (subtitle != null) ...<Widget>[
                            SizedBox(height: 6 * s),
                            Text(subtitle!, style: AppType.note(s, t.dim)),
                          ],
                        ],
                      ),
                    ),
                    if (titleTrailing != null) titleTrailing!,
                  ],
                ),
              ),
              SizedBox(height: 14 * s),
              Flexible(
                child: ListView(
                  controller: controller,
                  shrinkWrap: true,
                  padding: EdgeInsets.zero,
                  physics: const BouncingScrollPhysics(),
                  children: <Widget>[
                    Padding(padding: padding, child: child),
                    SizedBox(height: 12 * s),
                  ],
                ),
              ),
              if (footer != null)
                Padding(
                  padding: EdgeInsetsDirectional.fromSTEB(22, 10, 22, 26 * s + 8),
                  child: footer!,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
