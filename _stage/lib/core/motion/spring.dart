import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/physics.dart';

import 'haptics.dart';

/// 弹簧物理（开发文档 §7.6）：stiffness 320 / damping 24 / mass 1。
abstract final class Spring {
  static const SpringDescription desc =
      SpringDescription(mass: 1, stiffness: 320, damping: 24);

  static AnimationController controller(TickerProvider vsync) =>
      AnimationController(vsync: vsync, duration: const Duration(milliseconds: 320));

  static void run(AnimationController c, {double from = 0, double to = 1}) {
    c.value = from;
    c.animateWith(SpringSimulation(desc, from, to, 0));
  }
}

/// 动效时长表（§7.6）。
abstract final class Dur {
  static const Duration tab = Duration(milliseconds: 220);
  static const Duration capsule = Duration(milliseconds: 320);
  static const Duration searchOpen = Duration(milliseconds: 300);
  static const Duration push = Duration(milliseconds: 380);
  static const Duration press = Duration(milliseconds: 140);
  static const Duration dock = Duration(milliseconds: 260);
  static const Duration highlight = Duration(milliseconds: 180);
  static const Duration counter = Duration(milliseconds: 500);
  static const Duration stagger = Duration(milliseconds: 40);
}

/// 曲线表（§7.6）。
abstract final class Curves2 {
  static const Curve tab = Curves.easeOutCubic;
  static const Curve searchOpen = Curves.easeOutQuint;
  static const Curve press = Curves.easeOut;
  static const Curve dock = Curves.easeInOut;
  static const Curve highlight = Curves.easeOut;
  static const Curve counter = Curves.easeOutCubic;
}

/// 通用按压：scale 1.0 → 0.975，140ms easeOut，松手回弹。
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.scale = 0.975,
    this.behavior = HitTestBehavior.opaque,
    this.haptic = HapticRole.tap,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double scale;
  final HitTestBehavior behavior;
  final HapticRole haptic;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  void _set(bool v) {
    if (_down == v) return;
    setState(() => _down = v);
  }

  /// 先给手感再执行动作：动作里可能立刻换页，换页那帧再震会漏。
  void _fire(VoidCallback action) {
    if (widget.haptic == HapticRole.select) {
      Haptics.instance.select();
    } else if (widget.haptic == HapticRole.tap) {
      Haptics.instance.tap();
    } else if (widget.haptic == HapticRole.confirm) {
      Haptics.instance.confirm();
    }
    action();
  }

  @override
  Widget build(BuildContext context) {
    final interactive = widget.onTap != null || widget.onLongPress != null;
    if (!interactive) return widget.child;
    return GestureDetector(
      behavior: widget.behavior,
      onTapDown: (_) => _set(true),
      onTapCancel: () => _set(false),
      onTapUp: (_) => _set(false),
      onTap: widget.onTap == null ? null : () => _fire(widget.onTap!),
      onLongPress:
          widget.onLongPress == null ? null : () => _fire(widget.onLongPress!),
      child: AnimatedScale(
        scale: _down ? widget.scale : 1.0,
        duration: Dur.press,
        curve: Curves2.press,
        child: widget.child,
      ),
    );
  }
}

/// 列表首屏淡入：dy 12→0 + opacity 0→1，每项 +40ms（§7.6）。
class StaggerIn extends StatefulWidget {
  const StaggerIn({
    super.key,
    required this.child,
    this.index = 0,
    this.enabled = true,
    this.window = 10,
  });

  final Widget child;
  final int index;
  final bool enabled;
  final int window;

  @override
  State<StaggerIn> createState() => _StaggerInState();
}

class _StaggerInState extends State<StaggerIn> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 380),
  );

  /// 延迟计时器：列表滚出视口就取消，别让它在树拆掉之后还挂着。
  Timer? _delay;

  @override
  void initState() {
    super.initState();
    if (!widget.enabled || widget.index >= widget.window) {
      _c.value = 1;
    } else {
      final delay = widget.index * 40;
      _delay = Timer(Duration(milliseconds: delay), () {
        if (mounted) _c.forward();
      });
    }
  }

  @override
  void dispose() {
    _delay?.cancel();
    _delay = null;
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled || widget.index >= widget.window) return widget.child;
    final curved = CurvedAnimation(parent: _c, curve: Curves.easeOut);
    return AnimatedBuilder(
      animation: curved,
      builder: (BuildContext ctx, Widget? child) => Opacity(
        opacity: curved.value.clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(0, 12 * (1 - curved.value)),
          child: child,
        ),
      ),
      child: widget.child,
    );
  }
}
