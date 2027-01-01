import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../core/motion/haptics.dart';
import '../core/motion/spring.dart';
import '../core/theme/tokens.dart';
import '../core/theme/typography.dart';
import 'glass_surface.dart';

/// 胶囊筛选/标签。`selected` 时 mint 描边 + mint 文字 + mint 底雾。
class GlassChip extends StatelessWidget {
  const GlassChip({
    super.key,
    required this.label,
    this.icon,
    this.color,
    this.selected = false,
    this.onTap,
    this.height = 44,
    this.count,
    this.enableBlur = false,
    this.radius = 34,
  });

  final String label;
  final IconData? icon;
  final Color? color;
  final bool selected;
  final VoidCallback? onTap;
  final double height;
  final int? count;
  final bool enableBlur;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final s = MediaQuery.sizeOf(context).width / 900.0;
    final accent = color ?? t.mint;
    final fg = selected ? accent : t.dim;

    return SizedBox(
      height: height,
      child: GlassSurface(
        radius: radius,
        enableBlur: enableBlur,
        blur: 10,
        highlightSide: GlassHighlight.top,
        borderColor: selected ? accent.withValues(alpha: 0.65) : t.border,
        tint: selected ? accent.withValues(alpha: t.isDark ? 0.14 : 0.16) : t.glassTint,
        padding: EdgeInsetsDirectional.symmetric(horizontal: 18 * s, vertical: 6 * s),
        onTap: onTap,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (icon != null) ...<Widget>[
              Icon(icon, size: 18 * s, color: fg),
              SizedBox(width: 8 * s),
            ],
            Text(label, style: AppType.tag(s, fg)),
            if (count != null) ...<Widget>[
              SizedBox(width: 7 * s),
              Text(
                '$count',
                style: AppType.monoSmall(s, selected ? accent : t.dim2),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class GlassSegItem<T> {
  const GlassSegItem({required this.value, required this.label, this.icon});

  final T value;
  final String label;
  final IconData? icon;
}

/// 分段控件：胶囊指示器随选中项弹簧位移（§7.9②，深色 ink 胶囊 / 浅色纯白胶囊）。
class GlassSeg<T> extends StatelessWidget {
  const GlassSeg({
    super.key,
    required this.items,
    required this.value,
    required this.onChanged,
    this.height = 52,
    this.accent,
  });

  final List<GlassSegItem<T>> items;
  final T value;
  final ValueChanged<T> onChanged;
  final double height;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final s = MediaQuery.sizeOf(context).width / 900.0;
    final idx = items.indexWhere((GlassSegItem<T> e) => e.value == value);
    final selected = idx < 0 ? 0 : idx;

    return SizedBox(
      height: height,
      child: GlassSurface(
        radius: height / 2,
        enableBlur: false,
        highlightSide: GlassHighlight.none,
        tint: t.isDark ? t.glassTint : const Color(0x00000000),
        borderColor: t.line.withValues(alpha: 0.55),
        padding: const EdgeInsets.all(4),
        child: LayoutBuilder(
          builder: (BuildContext ctx, BoxConstraints c) {
            final itemW = c.maxWidth / items.length;
            return Stack(
              children: <Widget>[
                AnimatedPositioned(
                  duration: Dur.capsule,
                  curve: Curves2.tab,
                  left: itemW * selected,
                  top: 0,
                  bottom: 0,
                  width: itemW,
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(height / 2 - 4),
                      color: t.isDark
                          ? t.ink.withValues(alpha: 0.92)
                          : t.bgSoft.withValues(alpha: 0.98),
                      border: Border.all(
                        color: t.isDark ? Colors.transparent : t.line,
                      ),
                      boxShadow: t.isDark
                          ? null
                          : const <BoxShadow>[
                              BoxShadow(
                                color: Color(0x14111824),
                                blurRadius: 8,
                                offset: Offset(0, 2),
                              ),
                            ],
                    ),
                  ),
                ),
                Row(
                  children: <Widget>[
                    for (final GlassSegItem<T> e in items)
                      Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => onChanged(e.value),
                          child: Center(
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: <Widget>[
                                if (e.icon != null) ...<Widget>[
                                  Icon(
                                    e.icon,
                                    size: 17 * s,
                                    color: e.value == value
                                        ? (t.isDark ? t.bg : t.ink)
                                        : t.dim,
                                  ),
                                  SizedBox(width: 6 * s),
                                ],
                                Text(
                                  e.label,
                                  style: AppType.tag(s, Colors.transparent).copyWith(
                                    color: e.value == value
                                        ? (t.isDark ? t.bg : t.ink)
                                        : t.dim,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// 开关：52×30 胶囊，开态 mint。
class GlassToggle extends StatelessWidget {
  const GlassToggle({
    super.key,
    required this.value,
    required this.onChanged,
    this.activeColor,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final Color? activeColor;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final s = MediaQuery.sizeOf(context).width / 900.0;
    final active = activeColor ?? t.mint;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onChanged == null ? null : () => onChanged!(!value),
      child: AnimatedContainer(
        duration: Dur.tab,
        curve: Curves2.tab,
        width: 62 * s,
        height: 36 * s,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(36),
          color: value ? active.withValues(alpha: 0.85) : t.line.withValues(alpha: 0.7),
        ),
        child: AnimatedAlign(
          duration: Dur.capsule,
          curve: Curves2.tab,
          alignment: value ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
          child: Container(
            width: 30 * s,
            height: 30 * s,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: value ? t.bg : t.dim2,
              boxShadow: const <BoxShadow>[
                BoxShadow(color: Color(0x33000000), blurRadius: 4, offset: Offset(0, 1)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 图标按钮（42×42 玻璃圆）。
class GlassIconButton extends StatelessWidget {
  const GlassIconButton({
    super.key,
    required this.icon,
    this.onTap,
    this.size = 42,
    this.color,
    this.badge,
  });

  final IconData icon;
  final VoidCallback? onTap;
  final double size;
  final Color? color;
  final int? badge;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final s = MediaQuery.sizeOf(context).width / 900.0;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          GlassSurface(
            radius: size / 2,
            enableBlur: false,
            highlightSide: GlassHighlight.top,
            padding: EdgeInsets.zero,
            onTap: onTap,
            child: Center(
              child: Icon(icon, size: size * 0.46, color: color ?? t.inkSoft),
            ),
          ),
          if (badge != null && badge! > 0)
            PositionedDirectional(
              top: -2 * s,
              end: -2 * s,
              child: Container(
                padding: EdgeInsetsDirectional.symmetric(horizontal: 6 * s, vertical: 1 * s),
                decoration: BoxDecoration(
                  color: t.rose,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '$badge',
                  style: AppType.monoSmall(s, t.isDark ? t.bg : Colors.white),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// 胶囊按钮（次级动作）。
class GlassPillButton extends StatelessWidget {
  const GlassPillButton({
    super.key,
    required this.label,
    this.icon,
    this.onTap,
    this.height = 56,
    this.color,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final double height;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final s = MediaQuery.sizeOf(context).width / 900.0;
    final fg = color ?? t.ink;
    return SizedBox(
      height: height,
      child: GlassSurface(
        radius: height / 2,
        highlightSide: GlassHighlight.top,
        onTap: onTap,
        borderColor: (color ?? t.border).withValues(alpha: color == null ? 0.19 : 0.6),
        padding: EdgeInsetsDirectional.symmetric(horizontal: 24 * s),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (icon != null) ...<Widget>[
              Icon(icon, size: 19 * s, color: fg),
              SizedBox(width: 9 * s),
            ],
            Text(label, style: AppType.tag(s, fg)),
          ],
        ),
      ),
    );
  }
}

/// 主按钮：mint 实心胶囊。
class FilledMintButton extends StatelessWidget {
  const FilledMintButton({
    super.key,
    required this.label,
    this.icon,
    this.onTap,
    this.height = 60,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final double height;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final s = MediaQuery.sizeOf(context).width / 900.0;
    return SizedBox(
      height: height,
      child: Pressable(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(height / 2),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: <Color>[t.mint, t.mintDeep],
            ),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: t.mint.withValues(alpha: 0.34),
                blurRadius: 22,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              if (icon != null) ...<Widget>[
                Icon(icon, size: 20 * s, color: t.isDark ? t.bg : Colors.white),
                SizedBox(width: 9 * s),
              ],
              Text(
                label,
                style: AppType.tag(s, t.isDark ? t.bg : Colors.white).copyWith(
                  fontSize: 20 * s,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 语言/设置行左侧 50×50 图标块。
class LeadTile extends StatelessWidget {
  const LeadTile({
    super.key,
    required this.text,
    this.size = 50,
    this.color,
  });

  final String text;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final s = MediaQuery.sizeOf(context).width / 900.0;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.3),
        color: (color ?? t.dim).withValues(alpha: t.isDark ? 0.12 : 0.10),
        border: Border.all(color: t.line.withValues(alpha: 0.55)),
      ),
      child: Text(
        text,
        textDirection: TextDirection.ltr,
        style: AppType.monoSmall(s, color ?? t.inkSoft).copyWith(
          fontSize: size * 0.34,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// 选中勾（语言行 / 开关态）。
class CheckDot extends StatelessWidget {
  const CheckDot({super.key, required this.selected, this.size = 26});

  final bool selected;
  final double size;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    if (!selected) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: t.line),
        ),
      );
    }
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: t.mint,
        boxShadow: <BoxShadow>[
          BoxShadow(color: t.mint.withValues(alpha: 0.4), blurRadius: 12),
        ],
      ),
      child: Icon(Icons.check, size: size * 0.62, color: t.isDark ? t.bg : Colors.white),
    );
  }
}

/// 复制成功提示条（3 s 回弹，§6.14）。
class CopiedPill extends StatefulWidget {
  const CopiedPill({
    super.key,
    required this.show,
    required this.label,
    this.color,
  });

  final bool show;
  final String label;
  final Color? color;

  @override
  State<CopiedPill> createState() => _CopiedPillState();
}

class _CopiedPillState extends State<CopiedPill> {
  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final s = MediaQuery.sizeOf(context).width / 900.0;
    final c = widget.color ?? t.mint;
    return AnimatedOpacity(
      opacity: widget.show ? 1 : 0,
      duration: Dur.highlight,
      child: AnimatedScale(
        scale: widget.show ? 1 : 0.88,
        duration: Dur.press,
        curve: Curves2.press,
        child: Container(
          padding: EdgeInsetsDirectional.symmetric(horizontal: 12 * s, vertical: 5 * s),
          decoration: BoxDecoration(
            color: c.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: c.withValues(alpha: 0.5)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(Icons.check_rounded, size: 15 * s, color: c),
              SizedBox(width: 5 * s),
              Text(widget.label, style: AppType.tag(s, c).copyWith(fontSize: 15 * s)),
            ],
          ),
        ),
      ),
    );
  }
}

/// 统一复制 + 触感反馈 + 3 s 回弹（纯本地，零 url_launcher）。
Future<void> copyWithFeedback(
  BuildContext context, {
  required String text,
  ValueChanged<bool>? onState,
}) async {
  await Clipboard.setData(ClipboardData(text: text));
  Haptics.instance.confirm();
  onState?.call(true);
  Timer(const Duration(seconds: 3), () => onState?.call(false));
}
