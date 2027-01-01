import 'package:material_ui/material_ui.dart';

import '../../../core/theme/tokens.dart';
import '../../../core/theme/typography.dart';
import '../../../core/util/design_scale.dart';
import '../../../data/models.dart';
import '../../../glass/glass_card.dart';
import '../../../glass/glass_chip.dart';
import '../../../l10n/gen/app_localizations.dart';

/// 来源与校验：完整 sha256（ltr）+ 原文语言 + 源链接（§14.1 屏 06）。
class ProvenanceRow extends StatefulWidget {
  const ProvenanceRow({super.key, required this.entry});

  final PromptEntry entry;

  @override
  State<ProvenanceRow> createState() => _ProvenanceRowState();
}

class _ProvenanceRowState extends State<ProvenanceRow> {
  bool _copied = false;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final s = context.s;
    final l = AppL10n.of(context);

    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(40 * s, 22 * s, 40 * s, 0),
      child: GlassCard(
        radius: R.card * s,
        padding: EdgeInsets.all(20 * s),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Text(l.detailProvenance, style: AppType.cardTitle(s, t.ink)),
                const Spacer(),
                CopiedPill(show: _copied, label: l.commonCopied),
              ],
            ),
            SizedBox(height: 14 * s),
            GestureDetector(
              onTap: () async {
                setState(() => _copied = true);
                await copyWithFeedback(context, text: widget.entry.sha256);
                if (mounted) setState(() => _copied = false);
              },
              child: Text(
                widget.entry.sha256,
                textDirection: TextDirection.ltr,
                style: AppType.monoSmall(s, t.dim).copyWith(height: 1.5),
              ),
            ),
            SizedBox(height: 14 * s),
            _Row(label: l.detailOriginalLanguage, value: widget.entry.language),
            SizedBox(height: 8 * s),
            _Row(
              label: 'source',
              value: widget.entry.sourceUrl.isEmpty ? '—' : widget.entry.sourceUrl,
              ltr: true,
            ),
            SizedBox(height: 8 * s),
            _Row(label: 'updated', value: widget.entry.updatedAt, ltr: true),
          ],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.value, this.ltr = false});

  final String label;
  final String value;
  final bool ltr;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final s = context.s;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SizedBox(
          width: 170 * s,
          child: Text(label, style: AppType.note(s, t.dim2)),
        ),
        Expanded(
          child: Text(
            value,
            textDirection: ltr ? TextDirection.ltr : null,
            style: AppType.note(s, t.inkSoft),
          ),
        ),
      ],
    );
  }
}
