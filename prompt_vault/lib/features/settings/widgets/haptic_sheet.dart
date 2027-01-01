import 'package:material_ui/material_ui.dart';

import '../../../core/motion/haptics.dart';
import '../../../core/motion/spring.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/theme/typography.dart';
import '../../../core/util/design_scale.dart';
import '../../../glass/glass_chip.dart';
import '../../../glass/sheet_scaffold.dart';

/// 打开「震动强度」弹层（§14.1 屏 04 子层）：三档即时生效，弹层保持打开。
Future<void> showHapticSheet(BuildContext context, {VoidCallback? onChanged}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (BuildContext ctx) => HapticSheet(onChanged: onChanged),
  );
}

class HapticSheet extends StatefulWidget {
  const HapticSheet({super.key, this.onChanged});

  /// 选中档位后回调节面，让设置行上的「轻 / 中等 / 重」同帧刷新。
  final VoidCallback? onChanged;

  @override
  State<HapticSheet> createState() => _HapticSheetState();
}

class _HapticSheetState extends State<HapticSheet> {
  late HapticLevel _level = Haptics.instance.level;

  void _pick(HapticLevel v) {
    setState(() => _level = v);
    Haptics.instance.setLevel(v);
    // 先落档位再震，用户立刻听到/感到自己选的那一档。
    Haptics.instance.select();
    widget.onChanged?.call();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return DraggableScrollableSheet(
      initialChildSize: 0.52,
      minChildSize: 0.40,
      maxChildSize: 0.80,
      expand: false,
      builder: (BuildContext ctx, ScrollController scroll) {
        return SheetScaffold(
          title: '震动强度',
          subtitle: '按键与切页时的反馈力度；关掉「按键震动」后全部静默。',
          controller: scroll,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              for (final HapticLevel v in HapticLevel.values)
                _LevelRow(
                  level: v,
                  selected: v == _level,
                  onTap: () => _pick(v),
                ),
              SizedBox(height: 6 * s),
            ],
          ),
        );
      },
    );
  }
}

/// 单行档位：首字方块 + 档名 / 一句说明 + 选中对勾。
class _LevelRow extends StatelessWidget {
  const _LevelRow({
    required this.level,
    required this.selected,
    required this.onTap,
  });

  final HapticLevel level;
  final bool selected;
  final VoidCallback onTap;

  static const Map<HapticLevel, String> _initial = <HapticLevel, String>{
    HapticLevel.light: '轻',
    HapticLevel.medium: '中',
    HapticLevel.heavy: '重',
  };

  static const Map<HapticLevel, String> _note = <HapticLevel, String>{
    HapticLevel.light: '几乎无感，只给一下最轻的触碰',
    HapticLevel.medium: '默认档，手感清楚又不吵',
    HapticLevel.heavy: '明显一下，适合盲操作确认',
  };

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final s = context.s;
    final String initial = _initial[level] ?? level.label;
    final String note = _note[level] ?? '';

    return Padding(
      padding: EdgeInsetsDirectional.only(top: 10 * s),
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: Dur.capsule,
          curve: Curves2.tab,
          height: 72 * s,
          padding: EdgeInsetsDirectional.symmetric(horizontal: 16 * s),
          decoration: BoxDecoration(
            color: selected
                ? t.amber.withValues(alpha: t.isDark ? 0.10 : 0.08)
                : t.glassTint,
            borderRadius: BorderRadius.circular(R.tile * s),
            border: Border.all(
              color: selected
                  ? t.amber.withValues(alpha: 0.55)
                  : t.line.withValues(alpha: 0.45),
            ),
          ),
          child: Row(
            children: <Widget>[
              LeadTile(
                text: initial,
                size: 46 * s,
                color: selected ? t.amber : t.dim,
              ),
              SizedBox(width: 14 * s),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Text(
                      level.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppType.cardTitle(s, selected ? t.ink : t.inkSoft)
                          .copyWith(fontSize: 21 * s),
                    ),
                    SizedBox(height: 2 * s),
                    Text(
                      note,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppType.note(s, t.dim2),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 10 * s),
              CheckDot(selected: selected, size: 26 * s),
            ],
          ),
        ),
      ),
    );
  }
}
