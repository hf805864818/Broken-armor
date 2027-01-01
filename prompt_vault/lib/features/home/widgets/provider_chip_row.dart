import 'package:material_ui/material_ui.dart';

import '../../../core/motion/spring.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/theme/typography.dart';
import '../../../core/util/design_scale.dart';
import '../../../data/models.dart';
import '../../../glass/glass_chip.dart';

/// 提供方胶囊横滑条：32 个 chip，高 44，左右出血到 40 设计边距（§14.1 屏 01）。
class ProviderChipRow extends StatefulWidget {
  const ProviderChipRow({
    super.key,
    required this.providers,
    required this.total,
    required this.selected,
    required this.onSelect,
  });

  final List<PromptProvider> providers;

  /// ALL 胶囊的计数 = 全部条目数（v1.5 补：之前 ALL 没有数字，也没有总数）。
  final int total;
  final String? selected;
  final ValueChanged<String?> onSelect;

  @override
  State<ProviderChipRow> createState() => _ProviderChipRowState();
}

class _ProviderChipRowState extends State<ProviderChipRow> {
  final ScrollController _ctl = ScrollController();

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final s = context.s;
    // 只展示真有条目的提供方：count == 0 的 chip 点下去是空列表，属于噪音。
    final shown = <PromptProvider>[
      for (final PromptProvider p in widget.providers)
        if (p.count > 0) p,
    ];

    return SizedBox(
      height: 44 * s,
      child: ListView.separated(
        controller: _ctl,
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        padding: EdgeInsetsDirectional.fromSTEB(40 * s, 0, 40 * s, 0),
        itemCount: shown.length + 1,
        separatorBuilder: (BuildContext context, int i) => SizedBox(width: 10 * s),
        itemBuilder: (BuildContext context, int i) {
          if (i == 0) {
            final on = widget.selected == null;
            return GlassChip(
              label: 'ALL',
              count: widget.total,
              height: 44 * s,
              radius: R.pill * s,
              color: t.mint,
              selected: on,
              onTap: () => widget.onSelect(null),
            );
          }
          final p = shown[i - 1];
          final on = widget.selected == p.id;
          final accent = _accentFor(t, p.colorKey);
          return GlassChip(
            label: p.name,
            count: p.count,
            height: 44 * s,
            radius: R.pill * s,
            color: accent,
            selected: on,
            onTap: () => widget.onSelect(on ? null : p.id),
          );
        },
      ),
    );
  }
}

Color _accentFor(AppTokens t, String key) => switch (key) {
      'violet' => t.violet,
      'amber' => t.amber,
      'azure' => t.azure,
      'rose' => t.rose,
      'teal' => t.teal,
      _ => t.mint,
    };

/// 区块标题：h3 + 右侧计数/动作。
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.trailing,
    this.onTap,
  });

  final String title;
  final String? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final s = context.s;

    final row = Padding(
      padding: EdgeInsetsDirectional.fromSTEB(40 * s, 0, 40 * s, 0),
      child: Row(
        children: <Widget>[
          Expanded(child: Text(title, style: AppType.h3(s, t.ink))),
          if (trailing != null)
            Text(
              trailing!,
              style: AppType.note(s, t.dim2).copyWith(
                fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
              ),
            ),
        ],
      ),
    );

    if (onTap == null) return row;
    return Pressable(onTap: onTap, child: row);
  }
}

/// 玻璃小标签（提供方 / 标签），features 层不带字面颜色。
class MiniPill extends StatelessWidget {
  const MiniPill({
    super.key,
    required this.label,
    this.color,
    this.mono = false,
  });

  final String label;
  final Color? color;
  final bool mono;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final s = context.s;
    final c = color ?? t.dim2;

    return Container(
      padding: EdgeInsetsDirectional.symmetric(horizontal: 12 * s, vertical: 6 * s),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(R.tile * s),
        color: c.withValues(alpha: t.isDark ? 0.14 : 0.10),
        border: Border.all(color: c.withValues(alpha: t.isDark ? 0.28 : 0.22), width: 1),
      ),
      child: Text(
        label,
        style: (mono ? AppType.monoSmall(s, c) : AppType.tag(s, c)).copyWith(height: 1.2),
      ),
    );
  }
}
