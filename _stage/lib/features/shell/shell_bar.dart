import 'package:material_ui/material_ui.dart';

import '../../core/motion/spring.dart';
import '../../core/motion/haptics.dart';
import '../../core/theme/tokens.dart';
import '../../core/theme/typography.dart';
import '../../core/util/design_scale.dart';
import '../../glass/glass_surface.dart';
import '../../l10n/gen/app_localizations.dart';

/// 底部浮动导航：左玻璃条（4 tab）+ 12 缝 + 右搜索球 78（§14.1 屏 01）。
/// v1.5：整体收紧 —— 外边距 14 / 内 padding 6·6 / 条高 58 / 缝 12 / 球 78，留出更大内容区。
/// v1.6：按手机比例重排 —— 外边距 26、内边距 7、条高 78、图标 32；
/// 搜索从右侧独立球体并进胶囊第五格，胶囊限宽 460，宽屏居中而不拉满。
class ShellBar extends StatelessWidget {
  const ShellBar({
    super.key,
    required this.index,
    required this.onSelect,
    required this.onSearch,
    this.hidden = false,
  });

  final int index;
  final ValueChanged<int> onSelect;
  final VoidCallback onSearch;
  final bool hidden;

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
          padding: EdgeInsetsDirectional.fromSTEB(26 * s, 0, 26 * s, bottomInset + 14 * s),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: 460 * s),
                child: GlassSurface(
                  radius: R.dock * s,
                  blur: Blur.dock,
                  tint: t.glassTintDock,
                  borderColor: t.border,
                  highlightSide: GlassHighlight.top,
                  padding: EdgeInsetsDirectional.all(7 * s),
                  child: SizedBox(
                    height: 78 * s,
                    child: Row(
                      children: <Widget>[
                        for (var i = 0; i < items.length; i++)
                          Expanded(
                            child: _NavItem(
                              spec: items[i],
                              selected: i == index,
                              onTap: () => onSelect(i),
                              unreadDot: i == 1,
                            ),
                          ),
                        SizedBox(width: 6 * s),
                        _SearchSlot(onTap: onSearch),
                      ],
                    ),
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
      child: AnimatedContainer(
        duration: Dur.tab,
        curve: Curves2.tab,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(R.pill * s),
          color: selected ? t.mint.withValues(alpha: t.isDark ? 0.14 : 0.12) : Colors.transparent,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Stack(
              clipBehavior: Clip.none,
              children: <Widget>[
                Icon(selected ? spec.active : spec.idle, size: 32 * s, color: color),
                if (unreadDot)
                  PositionedDirectional(
                    top: -3 * s,
                    end: -4 * s,
                    child: Container(
                      width: 9 * s,
                      height: 9 * s,
                      decoration: BoxDecoration(shape: BoxShape.circle, color: t.rose),
                    ),
                  ),
              ],
            ),
            SizedBox(height: 5 * s),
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
      ),
    );
  }
}

/// 搜索格：胶囊里的第五项，方形圆角、薄荷渐变，与四个 tab 同高。
class _SearchSlot extends StatelessWidget {
  const _SearchSlot({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final s = context.s;

    return Pressable(
      onTap: onTap,
      haptic: HapticRole.select,
      child: Container(
        width: 72 * s,
        height: 72 * s,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(R.tile * s),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[
              t.mint.withValues(alpha: t.isDark ? 0.34 : 0.30),
              t.mintDeep.withValues(alpha: t.isDark ? 0.60 : 0.72),
            ],
          ),
          border: Border.all(color: t.mint.withValues(alpha: 0.52)),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: t.mint.withValues(alpha: t.isDark ? 0.30 : 0.22),
              blurRadius: Blur.orb,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Icon(Icons.search_rounded, size: 32 * s, color: t.ink),
      ),
    );
  }
}
