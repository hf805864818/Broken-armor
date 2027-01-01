import 'package:material_ui/material_ui.dart';

import '../../../core/motion/haptics.dart';
import '../../../core/motion/spring.dart';
import '../../../core/theme/typography.dart';
import '../../../core/util/design_scale.dart';

/// 一条左滑动作（v1.7 收藏页）。
class SwipeActionSpec {
  const SwipeActionSpec({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
}

/// 列表卡左滑露出操作按钮。
///
/// 手势仲裁说明：收藏页外面还套了一层横向 [PageView]（左右滑切分类），
/// 所以这里不跟 PageView 抢同一个方向——**短拖**开按钮，**长拖**（超过
/// 按钮总宽 + `overswipeExtra`）交给 `onOverswipe` 去翻页。这样「左滑取消收藏」
/// 和「左滑切栏目」都能用，不会互相吞掉。
///
/// `child` 外面没有额外裁剪：卡片自己带 40 设计边距，位移时左缘会滑出屏幕，
/// 观感上就是卡片被推出画面，右侧空出来的位置露出按钮。
class SwipeActions extends StatefulWidget {
  const SwipeActions({
    super.key,
    required this.child,
    required this.actions,
    this.actionWidth = 84,
    this.insetEnd = 40,
    this.insetBottom = 12,
    this.overswipeExtra = 46,
    this.onOverswipe,
  });

  final Widget child;
  final List<SwipeActionSpec> actions;

  /// 单枚按钮宽度（设计单位，内部乘 `s`）。
  final double actionWidth;

  /// 与 [child] 内部外边距对齐：按钮贴住卡片右缘。
  final double insetEnd;
  final double insetBottom;

  /// 超过「按钮总宽 + 这个值」就判定用户想翻页，而不是想露按钮。
  final double overswipeExtra;

  /// +1 = 向右下一栏目，-1 = 向左上一栏目。
  final ValueChanged<int>? onOverswipe;

  @override
  State<SwipeActions> createState() => _SwipeActionsState();
}

class _SwipeActionsState extends State<SwipeActions>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: Dur.tab,
  );

  /// 本次手势里朝「张开」方向累计的位移（px）。
  double _pull = 0;
  bool _handedOff = false;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  bool get _rtl => Directionality.of(context) == TextDirection.rtl;

  double _total(double s) => widget.actions.length * widget.actionWidth * s;

  void _open() => _c.animateTo(1, duration: Dur.tab, curve: Curves2.tab);

  void _close() {
    if (!mounted) return;
    _c.animateTo(0, duration: Dur.tab, curve: Curves2.tab);
  }

  void _onStart(DragStartDetails d) {
    _pull = 0;
    _handedOff = false;
    _c.stop();
  }

  void _onUpdate(DragUpdateDetails d, double s) {
    if (_handedOff) return;
    final double total = _total(s);
    if (total <= 0) return;
    // 朝露出按钮的方向（LTR 下是手指往左）为正。
    final double open = (_rtl ? d.delta.dx : -d.delta.dx) / total;
    if (open > 0) _pull += open * total;
    final double next = (_c.value + open).clamp(0.0, 1.0);
    if (next != _c.value) _c.value = next;

    final double over = total + widget.overswipeExtra * s;
    if (widget.onOverswipe != null && _pull > over) {
      _handedOff = true;
      Haptics.instance.select();
      widget.onOverswipe!(_rtl ? -1 : 1);
      _close();
    }
  }

  void _onEnd(DragEndDetails d) {
    if (_handedOff) return;
    final double v = _rtl ? d.velocity.pixelsPerSecond.dx : -d.velocity.pixelsPerSecond.dx;
    if (v.abs() > 320) {
      if (v > 0) {
        _open();
      } else {
        _close();
      }
      return;
    }
    if (_c.value >= 0.42) {
      _open();
    } else {
      _close();
    }
  }

  void _fire(SwipeActionSpec action) {
    _close();
    Haptics.instance.tap();
    action.onTap();
  }

  @override
  Widget build(BuildContext context) {
    final double s = context.s;
    final double total = _total(s);

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragStart: _onStart,
      onHorizontalDragUpdate: (DragUpdateDetails d) => _onUpdate(d, s),
      onHorizontalDragEnd: _onEnd,
      child: Stack(
        children: <Widget>[
          PositionedDirectional(
            end: widget.insetEnd * s,
            top: 0,
            bottom: widget.insetBottom * s,
            width: total,
            child: AnimatedBuilder(
              animation: _c,
              builder: (BuildContext c, Widget? panel) {
                final double p = _c.value;
                if (p <= 0.004) return const SizedBox.shrink();
                return Opacity(opacity: (p * 3).clamp(0.0, 1.0), child: panel);
              },
              child: ClipRRect(
                borderRadius: BorderRadius.circular(26 * s),
                child: Row(
                  children: <Widget>[
                    for (final SwipeActionSpec a in widget.actions)
                      Expanded(
                        child: _ActionButton(
                          spec: a,
                          onTap: () => _fire(a),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          AnimatedBuilder(
            animation: _c,
            builder: (BuildContext c, Widget? child) => Transform.translate(
              offset: Offset((_rtl ? 1 : -1) * total * _c.value, 0),
              child: child,
            ),
            child: widget.child,
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({required this.spec, required this.onTap});

  final SwipeActionSpec spec;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final double s = context.s;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        margin: EdgeInsetsDirectional.symmetric(horizontal: 1.5 * s),
        decoration: BoxDecoration(
          color: spec.color.withValues(alpha: 0.20),
          borderRadius: BorderRadius.circular(20 * s),
          border: Border.all(color: spec.color.withValues(alpha: 0.42)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Icon(spec.icon, size: 24 * s, color: spec.color),
            SizedBox(height: 6 * s),
            Text(
              spec.label,
              maxLines: 1,
              overflow: TextOverflow.clip,
              style: AppType.note(s, spec.color).copyWith(
                fontSize: 13 * s,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
