import 'package:material_ui/material_ui.dart';

import '../../../core/motion/spring.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/theme/typography.dart';
import '../../../core/util/design_scale.dart';
import '../../../glass/glass_surface.dart';
import '../../../l10n/gen/app_localizations.dart';

/// 首页页头：eyebrow + h2 + 副行 + 右侧同步球（§14.1 屏 01）。
///
/// v1.7：标题由 h1 降到 h2、eyebrow 与行距同步收窄、同步球 104 → 74，
/// 让首屏多露出半张卡片，页头不再压掉列表。
///
/// v1.7.1：真机上标题与同步球仍然压头（26.9pt / 53.3pt 视觉），再收一档：
/// 标题 34 → 26、eyebrow 13 → 11、副行 19 → 16、球 74 → 58 → 48（v1.7.2）、行距与上边距同比收紧。
class HomeHeader extends StatelessWidget {
  const HomeHeader({super.key, required this.syncing, this.onSync});

  final bool syncing;
  final VoidCallback? onSync;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final s = context.s;
    final l = AppL10n.of(context);
    final topInset = MediaQuery.paddingOf(context).top;

    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(40 * s, topInset + 16 * s, 40 * s, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  l.homeEyebrow,
                  style: AppType.tracked('', 11 * s, t.dim, 2.2 * s),
                ),
                SizedBox(height: 7 * s),
                Text(
                  l.homeTitle,
                  maxLines: 1,
                  overflow: TextOverflow.clip,
                  style: AppType.h2(s, t.ink)
                      .copyWith(fontSize: 26 * kTypeBoost * s, height: 1.14),
                ),
                SizedBox(height: 5 * s),
                Text(
                  l.homeSubtitle,
                  style: AppType.sub(s, t.dim)
                      .copyWith(fontSize: 16 * kTypeBoost * s),
                ),
              ],
            ),
          ),
          SizedBox(width: 8 * s),
          SyncOrb(syncing: syncing, onTap: onSync),
        ],
      ),
    );
  }
}

/// 同步球：48 玻璃圆 + 旋转弧；`syncing` 时 mint 高亮。
class SyncOrb extends StatefulWidget {
  const SyncOrb({super.key, required this.syncing, this.onTap, this.label});

  final bool syncing;
  final VoidCallback? onTap;
  final String? label;

  @override
  State<SyncOrb> createState() => _SyncOrbState();
}

class _SyncOrbState extends State<SyncOrb> with SingleTickerProviderStateMixin {
  late final AnimationController _spin = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );

  @override
  void initState() {
    super.initState();
    if (widget.syncing) _spin.repeat();
  }

  @override
  void didUpdateWidget(covariant SyncOrb oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.syncing && !_spin.isAnimating) {
      _spin.repeat();
    } else if (!widget.syncing && _spin.isAnimating) {
      _spin
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final s = context.s;
    final accent = widget.syncing ? t.mint : t.dim2;

    return Pressable(
      onTap: widget.onTap,
      child: GlassSurface(
        radius: 24 * s,
        blur: Blur.orb,
        tint: t.glassTint,
        borderColor: t.border,
        highlightSide: GlassHighlight.topLeft,
        padding: EdgeInsets.zero,
        child: SizedBox(
          width: 48 * s,
          height: 48 * s,
          child: Center(
            child: RotationTransition(
              turns: _spin,
              child: Icon(Icons.sync_rounded, size: 18 * s, color: accent),
            ),
          ),
        ),
      ),
    );
  }
}
