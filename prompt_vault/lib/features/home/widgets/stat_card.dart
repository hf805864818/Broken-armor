import 'package:material_ui/material_ui.dart';

import '../../../core/theme/tokens.dart';
import '../../../core/theme/typography.dart';
import '../../../core/util/design_scale.dart';
import '../../../glass/glass_surface.dart';
import '../../../l10n/gen/app_localizations.dart';

/// 统计卡：184 · 32 · 1.3 MB + 同步条（§14.1 屏 01）。
class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.entries,
    required this.providers,
    required this.size,
    required this.lastSync,
    this.progress = 1,
    this.syncing = false,
  });

  final int entries;
  final int providers;
  final String size;
  final String lastSync;
  final double progress;
  final bool syncing;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final s = context.s;
    final l = AppL10n.of(context);

    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(40 * s, 22 * s, 40 * s, 0),
      child: Transform(
        alignment: Alignment.center,
        // 静态透视：顶边微微后退，卡片读起来是一块立在极光上的厚玻璃。
        // 不跟手势转 —— 滚动列表里逐帧改矩阵既会抖，也会吃掉列表惯性。
        transform: Matrix4.identity()
          ..setEntry(3, 2, 0.0012)
          ..rotateX(0.05)
          ..rotateY(-0.012),
        child: _Frame(
          child: GlassSurface(
            radius: R.card,
            padding:
                EdgeInsetsDirectional.fromSTEB(22 * s, 20 * s, 22 * s, 20 * s),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: <Color>[
                t.mint.withValues(alpha: t.isDark ? 0.10 : 0.14),
                t.glassTint,
                t.violet.withValues(alpha: t.isDark ? 0.08 : 0.10),
              ],
              stops: const <double>[0.0, 0.55, 1.0],
            ),
            // 阴影交给外圈 _Frame 统一投，卡面保持干净。
            shadows: const <BoxShadow>[],
            highlightSide: GlassHighlight.topLeft,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: <Widget>[
                    _Stat(value: '$entries', label: l.homeStatEntries),
                    _Divider(s: s),
                    _Stat(value: '$providers', label: l.homeStatProviders),
                    _Divider(s: s),
                    _Stat(value: size, label: l.homeStatSize),
                  ],
                ),
                SizedBox(height: 20 * s),
                _SyncBar(progress: progress, syncing: syncing),
                SizedBox(height: 12 * s),
                Text(
                  l.homeSynced(lastSync),
                  style: AppType.note(s, t.dim2),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 立体外框：极光描边 + 底部加厚的「厚度边」+ 双层投影。
///
/// 只靠一层 BoxShadow 的卡片在任何背景上都像贴纸；底边比顶边厚 2px、
/// 再加一道 mint 溢光，才有玻璃板立在桌面上的体积感。
class _Frame extends StatelessWidget {
  const _Frame({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final s = context.s;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(R.card),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            t.mint.withValues(alpha: 0.34),
            t.spec.withValues(alpha: 0.22),
            t.violet.withValues(alpha: 0.26),
            t.line.withValues(alpha: 0.30),
          ],
          stops: const <double>[0.0, 0.38, 0.72, 1.0],
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: t.mint.withValues(alpha: t.isDark ? 0.16 : 0.12),
            blurRadius: 34 * s,
            spreadRadius: -6 * s,
            offset: Offset(0, 10 * s),
          ),
          ...t.shadow,
        ],
      ),
      child: Padding(
        padding:
            EdgeInsetsDirectional.fromSTEB(1.5 * s, 1.5 * s, 1.5 * s, 3.5 * s),
        child: child,
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final s = context.s;
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.clip,
            style: AppType.h2(s, t.ink).copyWith(
              fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
              // 数字自己带一层 mint 溢光：深浅两套主题下都是「浮在玻璃上」。
              shadows: <Shadow>[
                Shadow(
                  color: t.mint.withValues(alpha: t.isDark ? 0.26 : 0.20),
                  blurRadius: 14 * s,
                  offset: Offset(0, 2 * s),
                ),
              ],
            ),
          ),
          SizedBox(height: 6 * s),
          Text(label, style: AppType.note(s, t.dim2)),
        ],
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider({required this.s});

  final double s;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      width: 1,
      height: 44 * s,
      margin: EdgeInsetsDirectional.symmetric(horizontal: 14 * s),
      color: t.line.withValues(alpha: 0.6),
    );
  }
}

class _SyncBar extends StatelessWidget {
  const _SyncBar({required this.progress, required this.syncing});

  final double progress;
  final bool syncing;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final s = context.s;

    return ClipRRect(
      borderRadius: BorderRadius.circular(4 * s),
      child: SizedBox(
        height: 6 * s,
        child: Stack(
          children: <Widget>[
            Positioned.fill(
              child: ColoredBox(color: t.line.withValues(alpha: 0.5)),
            ),
            TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: progress.clamp(0.0, 1.0)),
              duration: const Duration(milliseconds: 700),
              curve: Curves.easeOutCubic,
              builder: (BuildContext context, double value, Widget? child) {
                return FractionallySizedBox(
                  alignment: AlignmentDirectional.centerStart,
                  widthFactor: value,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: <Color>[t.mintDeep, t.mint],
                      ),
                      // 条顶一道 spec 亮线，进度条才有圆管的弧面感。
                      border: Border(
                        top: BorderSide(
                          color: t.spec.withValues(alpha: 0.55),
                          width: 1,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
