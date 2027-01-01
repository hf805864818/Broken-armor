import 'package:material_ui/material_ui.dart';

import '../../../core/theme/tokens.dart';
import '../../../core/theme/typography.dart';
import '../../../core/util/design_scale.dart';
import '../../../data/models.dart';
import '../../../glass/glass_chip.dart';
import '../../../l10n/gen/app_localizations.dart';

/// 元信息条：sha256 前 8 位（可复制）+ 变量数 + 更新时间（§14.1 屏 06）。
class MetaBar extends StatefulWidget {
  const MetaBar({super.key, required this.entry});

  final PromptEntry entry;

  @override
  State<MetaBar> createState() => _MetaBarState();
}

class _MetaBarState extends State<MetaBar> {
  bool _copied = false;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final s = context.s;
    final l = AppL10n.of(context);
    final hash8 = widget.entry.sha256.length >= 8
        ? widget.entry.sha256.substring(0, 8)
        : widget.entry.sha256;

    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(40 * s, 6 * s, 40 * s, 0),
      child: Wrap(
        spacing: 10 * s,
        runSpacing: 10 * s,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: <Widget>[
          GestureDetector(
            onTap: () async {
              setState(() => _copied = true);
              await copyWithFeedback(context, text: widget.entry.sha256);
              if (mounted) setState(() => _copied = false);
            },
            child: Container(
              padding: EdgeInsetsDirectional.symmetric(horizontal: 12 * s, vertical: 7 * s),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(R.tile * s),
                color: t.bgSoft.withValues(alpha: t.isDark ? 0.5 : 0.9),
                border: Border.all(color: t.line.withValues(alpha: 0.8)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(Icons.fingerprint_rounded, size: 18 * s, color: t.dim2),
                  SizedBox(width: 8 * s),
                  Text(
                    hash8,
                    textDirection: TextDirection.ltr,
                    style: AppType.monoSmall(s, t.dim),
                  ),
                ],
              ),
            ),
          ),
          if (widget.entry.hasVars)
            _Pill(text: l.detailVarCount(widget.entry.vars.length), color: t.violet),
          _Pill(text: widget.entry.updatedAt, color: t.dim2),
          if (_copied) CopiedPill(show: true, label: l.commonCopied),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final s = context.s;
    return Container(
      padding: EdgeInsetsDirectional.symmetric(horizontal: 12 * s, vertical: 7 * s),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(R.tile * s),
        color: color.withValues(alpha: t.isDark ? 0.12 : 0.10),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(text, style: AppType.tag(s, color)),
    );
  }
}
