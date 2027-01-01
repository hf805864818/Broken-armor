import 'package:material_ui/material_ui.dart';

import '../../../core/theme/tokens.dart';
import '../../../core/theme/typography.dart';
import '../../../core/util/design_scale.dart';
import '../../../glass/glass_card.dart';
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
      child: GlassCard(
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
            style: AppType.h2(s, t.ink).copyWith(fontFeatures: const <FontFeature>[FontFeature.tabularFigures()]),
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
