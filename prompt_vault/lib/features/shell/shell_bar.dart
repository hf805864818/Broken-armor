import 'package:material_ui/material_ui.dart';

import '../../core/motion/spring.dart';
import '../../core/motion/haptics.dart';
import '../../core/theme/tokens.dart';
import '../../core/theme/typography.dart';
import '../../core/util/design_scale.dart';
import '../../glass/liquid_glass.dart';
import '../../l10n/gen/app_localizations.dart';

/// 底部浮动导航（§14.1 屏 01）。
///
/// v1.5：整体收紧 —— 外边距 14 / 内 padding 6·6 / 条高 58 / 缝 12 / 球 78。
/// v1.6：按手机比例重排 —— 外边距 26、内边距 7、条高 78、图标 32，胶囊限宽 460。
/// v1.7：两件事 ——
///   ① 搜索从胶囊第五格里**拿出来**，独立成右侧一颗球（用户明确要求「单独在旁边」）；
///   ② 材质从「磨砂玻璃」换成液态玻璃（`LiquidGlass`）：低模糊 + 背景提饱和 +
///      上缘扫光亮线 + 缓慢斜向 sheen；选中态改成一枚**滑动**的薄荷胶囊，
///      而不是每格自己淡入淡出。
/// v1.8：整体再收一档 —— 条高 78→68、图标 32→28、搜索球 86×92→76×80，
///   底部外边距 14→10，给正文多让出一行的高度。
/// v1.9：动态 tab 的红点不再写死常亮 —— 由 [showUnreadDot] 决定（`repo.totalUnread > 0`），
///   未读清零后红点随之消失。
class ShellBar extends StatelessWidget {
  const ShellBar({
    super.key,
    required this.index,
    required this.onSelect,
    required this.onSearch,
    this.hidden = false,
    this.showUnreadDot = false,
  });

  final int index;
  final ValueChanged<int> onSelect;
  final VoidCallback onSearch;
  final bool hidden;

  /// 动态 tab（第 2 格）右上角红点：仅在真的还有未读时亮。
  final bool showUnreadDot;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final s = context.s;
    final l = AppL10n.of(context);
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    final items = <_NavSpec>[
      _NavSpec(Icons.grid_view_rounded, Icons.grid_view_outlined, l.navHome),
      _NavSpec(Icons.bolt_rounded, Icons.bolt_outlined, l.navNews),
      _NavSpec(Icons.star_rounded, Icons.star_border_rounded, l.navFavorites),
      _NavSpec(Icons.tune_rounded, Icons.tune_outlined, l.navSettings),
    ];

    return AnimatedSlide(
      duration: Dur.dock,
      curve: Curves2.dock,
      offset: hidden ? const Offset(0, 1.35) : Offset.zero,
      child: AnimatedOpacity(
        duration: Dur.dock,
        opacity: hidden ? 0 : 1,
        child: Padding(
          // 搜索球独立占宽，左右外边距从 26 收到 14，否则胶囊会被挤窄。
          padding: EdgeInsetsDirectional.fromSTEB(14 * s, 0, 14 * s, bottomInset + 10 * s),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Flexible(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: 460 * s),
                  child: LiquidGlass(
                    radius: R.dock * s,
                    padding: EdgeInsetsDirectional.all(6 * s),
                    child: SizedBox(
                      height: 68 * s,
                      child: _NavStrip(
                        items: items,
                        index: index,
                        onSelect: onSelect,
                        showUnreadDot: showUnreadDot,
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(width: 10 * s),
              Pressable(
                onTap: onSearch,
                haptic: HapticRole.select,
                child: SizedBox(
                  width: 76 * s,
                  height: 80 * s,
                  child: LiquidGlass(
                    radius: 38 * s,
                    tint: t.mint.withValues(alpha: t.isDark ? 0.34 : 0.26),
                    glow: t.mint.withValues(alpha: t.isDark ? 0.34 : 0.26),
                    rim: t.mintHi.withValues(alpha: 0.72),
                    child: Icon(Icons.search_rounded, size: 30 * s, color: t.ink),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavSpec {
  const _NavSpec(this.active, this.idle, this.label);
  final IconData active;
  final IconData idle;
  final String label;
}

/// 四个 tab + 一枚滑动胶囊。胶囊用 `AnimatedPositioned` 走格，切页时是「液体挤过去」，
/// 不是四格各自变色。
class _NavStrip extends StatelessWidget {
  const _NavStrip({
    required this.items,
    required this.index,
    required this.onSelect,
    required this.showUnreadDot,
  });

  final List<_NavSpec> items;
  final int index;
  final ValueChanged<int> onSelect;
  final bool showUnreadDot;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final s = context.s;

    return LayoutBuilder(
      builder: (BuildContext ctx, BoxConstraints c) {
        final double cellW = c.maxWidth / items.length;
        return Stack(
          children: <Widget>[
            AnimatedPositionedDirectional(
              duration: Dur.tab,
              curve: Curves2.tab,
              start: cellW * index,
              top: 0,
              bottom: 0,
              width: cellW,
              child: Padding(
                padding: EdgeInsetsDirectional.symmetric(horizontal: 2.5 * s, vertical: 2.5 * s),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(R.pill * s),
                    gradient: LinearGradient(
                      begin: AlignmentDirectional.topStart,
                      end: AlignmentDirectional.bottomEnd,
                      colors: <Color>[
                        t.mint.withValues(alpha: t.isDark ? 0.22 : 0.18),
                        t.mint.withValues(alpha: t.isDark ? 0.10 : 0.08),
                      ],
                    ),
                    border: Border.all(color: t.mint.withValues(alpha: t.isDark ? 0.30 : 0.24)),
                  ),
                ),
              ),
            ),
            Row(
              children: <Widget>[
                for (var i = 0; i < items.length; i++)
                  Expanded(
                    child: _NavItem(
                      spec: items[i],
                      selected: i == index,
                      onTap: () => onSelect(i),
                      unreadDot: i == 1 && showUnreadDot,
                    ),
                  ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.spec,
    required this.selected,
    required this.onTap,
    this.unreadDot = false,
  });

  final _NavSpec spec;
  final bool selected;
  final VoidCallback onTap;
  final bool unreadDot;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final s = context.s;
    final color = selected ? t.mint : t.dim2;

    return Pressable(
      onTap: onTap,
      // 切 tab 只给最轻的一下；已经选中的那颗不震，避免连点嗡嗡响（F-52）。
      haptic: selected ? HapticRole.none : HapticRole.select,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Stack(
            clipBehavior: Clip.none,
            children: <Widget>[
              Icon(selected ? spec.active : spec.idle, size: 28 * s, color: color),
              if (unreadDot)
                PositionedDirectional(
                  top: -3 * s,
                  end: -4 * s,
                  child: Container(
                    width: 8 * s,
                    height: 8 * s,
                    decoration: BoxDecoration(shape: BoxShape.circle, color: t.rose),
                  ),
                ),
            ],
          ),
          SizedBox(height: 4 * s),
          Text(
            spec.label,
            maxLines: 1,
            overflow: TextOverflow.clip,
            style: AppType.tag(s, color).copyWith(
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
