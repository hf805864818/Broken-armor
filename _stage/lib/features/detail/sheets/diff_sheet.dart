import 'package:material_ui/material_ui.dart';

import '../../../core/theme/tokens.dart';
import '../../../core/theme/typography.dart';
import '../../../core/util/design_scale.dart';
import '../../../core/util/diff.dart';
import '../../../data/models.dart';
import '../../../data/repository.dart';
import '../../../glass/glass_chip.dart';
import '../../../glass/sheet_scaffold.dart';
import '../../../l10n/gen/app_localizations.dart';

/// 打开版本对比弹层（§14.1 屏 08）。少于 2 个版本时直接返回。
Future<void> showDiffSheet(BuildContext context, PromptEntry entry) async {
  if (entry.versions.length < 2) return;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (BuildContext ctx) => DiffSheet(entry: entry),
  );
}

class DiffSheet extends StatefulWidget {
  const DiffSheet({super.key, required this.entry});

  final PromptEntry entry;

  @override
  State<DiffSheet> createState() => _DiffSheetState();
}

class _DiffSheetState extends State<DiffSheet> {
  late int _from = widget.entry.versions.length - 2;
  late int _to = widget.entry.versions.length - 1;
  bool _onlyChanges = false;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final s = context.s;
    final l = AppL10n.of(context);
    final repo = RepoScope.of(context);
    final versions = widget.entry.versions;

    // 永远保证 from <= to：点反了自动纠正。
    final lo = _from <= _to ? _from : _to;
    final hi = _from <= _to ? _to : _from;
    final diff = repo.diffFor(widget.entry.slug, lo, hi);

    return DraggableScrollableSheet(
      initialChildSize: 0.86,
      minChildSize: 0.60,
      maxChildSize: 1.0,
      expand: false,
      builder: (BuildContext ctx, ScrollController ctl) {
        return SheetScaffold(
          controller: ctl,
          title: l.diffSheetTitle,
          subtitle: '${versions[lo].label} → ${versions[hi].label}',
          titleTrailing: DiffStatChip(
            added: diff.stat.added,
            removed: diff.stat.removed,
          ),
          footer: Row(
            children: <Widget>[
              Text(l.diffSheetOnlyChanges, style: AppType.sub(s, t.inkSoft)),
              const Spacer(),
              GlassToggle(
                value: _onlyChanges,
                onChanged: (bool v) => setState(() => _onlyChanges = v),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              _Picker(
                label: 'FROM',
                versions: versions,
                selected: lo,
                accent: t.rose,
                onSelect: (int i) => setState(() => _from = i),
              ),
              SizedBox(height: 10 * s),
              _Picker(
                label: 'TO',
                versions: versions,
                selected: hi,
                accent: t.mint,
                onSelect: (int i) => setState(() => _to = i),
              ),
              SizedBox(height: 18 * s),
              if (diff.lines.isEmpty)
                Padding(
                  padding: EdgeInsetsDirectional.symmetric(vertical: 24 * s),
                  child: Text(l.stateEmpty, style: AppType.sub(s, t.dim2)),
                )
              else
                DiffView(
                  lines: diff.lines,
                  onlyChanges: _onlyChanges,
                ),
              SizedBox(height: 10 * s),
            ],
          ),
        );
      },
    );
  }
}

class _Picker extends StatelessWidget {
  const _Picker({
    required this.label,
    required this.versions,
    required this.selected,
    required this.accent,
    required this.onSelect,
  });

  final String label;
  final List<EntryVersion> versions;
  final int selected;
  final Color accent;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final s = context.s;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label,
          style: AppType.tracked('', 14 * s, t.dim2, 2.4 * s),
        ),
        SizedBox(height: 8 * s),
        SizedBox(
          height: 44 * s,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            itemCount: versions.length,
            separatorBuilder: (BuildContext c, int i) => SizedBox(width: 8 * s),
            itemBuilder: (BuildContext c, int i) => GlassChip(
              label: versions[i].label,
              height: 44 * s,
              radius: R.pill * s,
              color: accent,
              selected: i == selected,
              onTap: () => onSelect(i),
            ),
          ),
        ),
      ],
    );
  }
}

/// `+48 / −12` 统计胶囊。
class DiffStatChip extends StatelessWidget {
  const DiffStatChip({
    super.key,
    required this.added,
    required this.removed,
  });

  final int added;
  final int removed;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final s = context.s;

    return Container(
      padding: EdgeInsetsDirectional.symmetric(horizontal: 12 * s, vertical: 6 * s),
      decoration: BoxDecoration(
        color: t.glassTint,
        borderRadius: BorderRadius.circular(R.pill * s),
        border: Border.all(color: t.line.withValues(alpha: 0.8)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text('+$added', style: AppType.monoSmall(s, t.mint)),
          SizedBox(width: 8 * s),
          Text('−$removed', style: AppType.monoSmall(s, t.rose)),
        ],
      ),
    );
  }
}

/// 双行号 diff 视图：`@@` hunk、增行 mint 14% 底 + 3px 竖条、删行 rose。
class DiffView extends StatelessWidget {
  const DiffView({
    super.key,
    required this.lines,
    this.onlyChanges = false,
  });

  final List<DiffLine> lines;
  final bool onlyChanges;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final s = context.s;

    final visible = onlyChanges
        ? <DiffLine>[for (final e in lines) if (e.isHunkHeader || e.isChanged) e]
        : lines;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(R.tile * s),
        border: Border.all(color: t.line.withValues(alpha: 0.7)),
        color: t.bg.withValues(alpha: t.isDark ? 0.35 : 0.04),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (final DiffLine line in visible) _DiffRow(line: line),
        ],
      ),
    );
  }
}

class _DiffRow extends StatelessWidget {
  const _DiffRow({required this.line});

  final DiffLine line;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final s = context.s;

    if (line.isHunkHeader) {
      return Container(
        padding: EdgeInsetsDirectional.symmetric(horizontal: 10 * s, vertical: 5 * s),
        color: t.violet.withValues(alpha: t.isDark ? 0.10 : 0.08),
        child: Text(
          line.hunk!,
          textDirection: TextDirection.ltr,
          style: AppType.monoSmall(s, t.violet),
        ),
      );
    }

    final Color bg = line.isAdd
        ? t.mint.withValues(alpha: 0.14)
        : line.isRemove
            ? t.rose.withValues(alpha: 0.14)
            : Colors.transparent;
    final Color bar = line.isAdd
        ? t.mint
        : line.isRemove
            ? t.rose
            : Colors.transparent;
    final Color fg = line.isChanged ? t.ink : t.dim;

    return Container(
      color: bg,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(width: 3 * s, color: bar),
          SizedBox(
            width: 40 * s,
            child: Text(
              line.oldNo?.toString() ?? '',
              textAlign: TextAlign.end,
              textDirection: TextDirection.ltr,
              style: AppType.monoSmall(s, t.dim2).copyWith(height: 1.5),
            ),
          ),
          SizedBox(width: 6 * s),
          SizedBox(
            width: 40 * s,
            child: Text(
              line.newNo?.toString() ?? '',
              textAlign: TextAlign.end,
              textDirection: TextDirection.ltr,
              style: AppType.monoSmall(s, t.dim2).copyWith(height: 1.5),
            ),
          ),
          SizedBox(width: 8 * s),
          Expanded(
            child: Padding(
              padding: EdgeInsetsDirectional.only(end: 10 * s),
              child: Text(
                line.text.isEmpty ? ' ' : line.text,
                style: AppType.monoSmall(s, fg).copyWith(height: 1.5),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
