import 'package:material_ui/material_ui.dart';

import '../../../core/theme/tokens.dart';
import '../../../core/theme/typography.dart';
import '../../../core/util/design_scale.dart';
import '../../../data/models.dart';
import '../../../data/repository.dart';
import '../../../glass/glass_chip.dart';
import '../../../glass/glass_surface.dart';
import '../../../glass/sheet_scaffold.dart';
import '../../../l10n/gen/app_localizations.dart';

/// 打开变量填充弹层，返回填好的值（null = 取消）。§14.1 屏 07
Future<Map<String, String>?> showVarsSheet(
  BuildContext context,
  PromptEntry entry, {
  Map<String, String> initial = const <String, String>{},
}) {
  return showModalBottomSheet<Map<String, String>>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (BuildContext ctx) => VarsSheet(entry: entry, initial: initial),
  );
}

enum _CopyMode { body, bodyWithVars, bodyMeta }

class VarsSheet extends StatefulWidget {
  const VarsSheet({
    super.key,
    required this.entry,
    this.initial = const <String, String>{},
  });

  final PromptEntry entry;
  final Map<String, String> initial;

  @override
  State<VarsSheet> createState() => _VarsSheetState();
}

class _VarsSheetState extends State<VarsSheet> {
  late final Map<String, TextEditingController> _fields = <String, TextEditingController>{
    for (final v in widget.entry.vars)
      v.name: TextEditingController(text: widget.initial[v.name] ?? v.initial),
  };
  _CopyMode _mode = _CopyMode.bodyWithVars;
  bool _remember = true;

  @override
  void dispose() {
    for (final c in _fields.values) {
      c.dispose();
    }
    super.dispose();
  }

  Map<String, String> get _values => <String, String>{
        for (final e in _fields.entries) e.key: e.value.text.trim(),
      };

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final s = context.s;
    final l = AppL10n.of(context);
    final repo = RepoScope.of(context);

    return DraggableScrollableSheet(
      initialChildSize: 0.78,
      minChildSize: 0.50,
      maxChildSize: 0.95,
      expand: false,
      builder: (BuildContext ctx, ScrollController ctl) {
        return GlassSurface(
          radius: R.sheet * s,
          blur: Blur.sheet,
          tint: t.bgSoft.withValues(alpha: t.isDark ? 0.92 : 0.96),
          borderColor: t.border,
          highlightSide: GlassHighlight.top,
          child: SheetScaffold(
            controller: ctl,
            title: l.varsSheetTitle,
            subtitle: l.varsSheetSubtitle,
            footer: Row(
              children: <Widget>[
                Expanded(
                  child: GlassPillButton(
                    label: l.commonCancel,
                    height: 56 * s,
                    onTap: () => Navigator.of(context).pop(),
                  ),
                ),
                SizedBox(width: 12 * s),
                Expanded(
                  flex: 2,
                  child: FilledMintButton(
                    label: l.commonDone,
                    icon: Icons.check_rounded,
                    height: 56 * s,
                    onTap: () => Navigator.of(context).pop(_values),
                  ),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                for (final v in widget.entry.vars) ...<Widget>[
                  Text(v.label, style: AppType.tag(s, t.dim)),
                  SizedBox(height: 8 * s),
                  _Field(
                    controller: _fields[v.name]!,
                    hint: v.hint.isEmpty ? '{{${v.name}}}' : v.hint,
                    onChanged: () => setState(() {}),
                  ),
                  SizedBox(height: 16 * s),
                ],
                SizedBox(height: 6 * s),
                Row(
                  children: <Widget>[
                    Text(l.varsLivePreview, style: AppType.tag(s, t.dim)),
                    const Spacer(),
                    GlassToggle(
                      value: _remember,
                      onChanged: (bool v) => setState(() => _remember = v),
                    ),
                  ],
                ),
                SizedBox(height: 10 * s),
                Container(
                  width: double.infinity,
                  constraints: BoxConstraints(maxHeight: 220 * s),
                  padding: EdgeInsets.all(14 * s),
                  decoration: BoxDecoration(
                    color: t.bg.withValues(alpha: t.isDark ? 0.55 : 0.05),
                    borderRadius: BorderRadius.circular(R.sheetInner * s),
                    border: Border.all(color: t.line.withValues(alpha: 0.7)),
                  ),
                  child: SingleChildScrollView(
                    child: Text(
                      repo.renderBody(widget.entry, _values),
                      style: AppType.monoSmall(s, t.inkSoft).copyWith(height: 1.55),
                    ),
                  ),
                ),
                SizedBox(height: 18 * s),
                Text(l.varsCopyMode, style: AppType.tag(s, t.dim)),
                SizedBox(height: 10 * s),
                GlassSeg<_CopyMode>(
                  height: 52 * s,
                  accent: t.mint,
                  value: _mode,
                  onChanged: (_CopyMode m) => setState(() => _mode = m),
                  items: const <GlassSegItem<_CopyMode>>[
                    GlassSegItem<_CopyMode>(value: _CopyMode.body, label: 'BODY'),
                    GlassSegItem<_CopyMode>(value: _CopyMode.bodyWithVars, label: 'VARS'),
                    GlassSegItem<_CopyMode>(value: _CopyMode.bodyMeta, label: 'META'),
                  ],
                ),
                SizedBox(height: 8 * s),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.controller,
    required this.hint,
    required this.onChanged,
  });

  final TextEditingController controller;
  final String hint;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final s = context.s;

    return Container(
      padding: EdgeInsetsDirectional.symmetric(horizontal: 16 * s, vertical: 4 * s),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(R.sheetInner * s),
        color: t.bgSoft.withValues(alpha: t.isDark ? 0.5 : 0.9),
        border: Border.all(color: t.line.withValues(alpha: 0.8)),
      ),
      child: TextField(
        controller: controller,
        onChanged: (_) => onChanged(),
        cursorColor: t.mint,
        style: AppType.body(s, t.ink),
        decoration: InputDecoration(
          border: InputBorder.none,
          isDense: true,
          hintText: hint,
          hintStyle: AppType.body(s, t.dim2),
        ),
      ),
    );
  }
}
