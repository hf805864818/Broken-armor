import 'package:material_ui/material_ui.dart';

import '../../core/theme/tokens.dart';
import '../../core/theme/typography.dart';
import '../../core/util/design_scale.dart';
import '../../data/models.dart';
import '../../data/repository.dart';
import '../../glass/async_shell.dart';
import '../../glass/glass_chip.dart';
import '../../glass/sheet_scaffold.dart';
import '../../l10n/gen/app_localizations.dart';
import 'sheets/diff_sheet.dart';
import 'sheets/vars_sheet.dart';
import 'widgets/body_markdown.dart';
import 'widgets/bottom_actions.dart';
import 'widgets/meta_bar.dart';
import 'widgets/provenance_row.dart';

/// 详情页（屏 06）：无底栏 push；顶栏 + 元信息 + 正文 + 来源 + 底部操作条。
class DetailPage extends StatefulWidget {
  const DetailPage({super.key, required this.slug});

  final String slug;

  @override
  State<DetailPage> createState() => _DetailPageState();
}

class _DetailPageState extends State<DetailPage> {
  final ScrollController _ctl = ScrollController();
  Map<String, String> _values = const <String, String>{};
  bool _copied = false;

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  Future<void> _fillVars(PromptEntry entry) async {
    final res = await showVarsSheet(context, entry, initial: _values);
    if (res == null || !mounted) return;
    setState(() => _values = res);
  }

  Future<void> _copy(PromptEntry entry) async {
    final repo = RepoScope.read(context);
    await copyWithFeedback(
      context,
      text: repo.renderBody(entry, _values),
      onState: (bool v) {
        if (mounted) setState(() => _copied = v);
      },
    );
  }

  Future<void> _primary(PromptEntry entry) async {
    if (entry.hasVars) {
      await _fillVars(entry);
      if (!mounted) return;
    }
    await _copy(entry);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final s = context.s;
    final l = AppL10n.of(context);
    final repo = RepoScope.of(context);
    final entry = repo.bySlug(widget.slug);
    final double topInset = MediaQuery.paddingOf(context).top;
    final double bottomInset = MediaQuery.paddingOf(context).bottom;

    if (entry == null) {
      return Scaffold(
        backgroundColor: t.bg,
        appBar: AppBar(backgroundColor: Colors.transparent, elevation: 0),
        body: AppErrorView(
          title: l.stateErrorTitle,
          message: widget.slug,
          retryLabel: l.commonRetry,
          onRetry: () => Navigator.of(context).maybePop(),
        ),
      );
    }

    final canCompare = entry.versions.length >= 2;

    return Scaffold(
      backgroundColor: t.bg,
      body: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          AuroraBackdrop(
            seed: 11,
            child: CustomScrollView(
              controller: _ctl,
              slivers: <Widget>[
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsetsDirectional.fromSTEB(
                      40 * s,
                      topInset + 78 * s,
                      40 * s,
                      0,
                    ),
                    child: Text(
                      entry.title,
                      style: AppType.h2(s, t.ink),
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsetsDirectional.fromSTEB(
                      40 * s,
                      12 * s,
                      40 * s,
                      0,
                    ),
                    child: Text(
                      entry.summary,
                      style: AppType.sub(s, t.dim),
                    ),
                  ),
                ),
                SliverToBoxAdapter(child: MetaBar(entry: entry)),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsetsDirectional.fromSTEB(
                      40 * s,
                      20 * s,
                      40 * s,
                      0,
                    ),
                    child: BodyMarkdown(
                      entry: entry,
                      values: _values,
                      onVarTap: (String name) => _fillVars(entry),
                    ),
                  ),
                ),
                // 正文之后的来源卡：正文短时沉到底部操作条上方，
                // 正文长于视口时 Spacer 收成 0，来源卡紧跟正文 22*s。
                // 尾部留出 BottomActions 的高度（18*s 外边距 + 72*s 条高 + 18*s 呼吸）。
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      const Spacer(),
                      ProvenanceRow(entry: entry),
                      SizedBox(height: bottomInset + 108 * s),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // 顶部固定栏：收藏 / 复制（返回交左侧边缘右滑手势）
          PositionedDirectional(
            top: 0,
            start: 0,
            end: 0,
            child: _TopBar(
              starred: entry.starred,
              copied: _copied,
              copiedLabel: l.commonCopied,
              onStar: () => repo.toggleStar(entry.slug),
              onCopy: () => _copy(entry),
            ),
          ),
          PositionedDirectional(
            start: 0,
            end: 0,
            bottom: 0,
            child: BottomActions(
              starred: entry.starred,
              hasVersions: entry.versions.isNotEmpty,
              canCompare: canCompare,
              primaryLabel: entry.hasVars ? l.varsSheetTitle : l.detailCopy,
              onStar: () => repo.toggleStar(entry.slug),
              onVersions: () => showDiffSheet(context, entry),
              onPrimary: () => _primary(entry),
            ),
          ),
        ],
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.starred,
    required this.copied,
    required this.copiedLabel,
    required this.onStar,
    required this.onCopy,
  });

  final bool starred;
  final bool copied;
  final String copiedLabel;
  final VoidCallback onStar;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final s = context.s;
    final topInset = MediaQuery.paddingOf(context).top;

    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(24 * s, topInset + 10 * s, 24 * s, 0),
      child: Row(
        children: <Widget>[
          const Spacer(),
          CopiedPill(show: copied, label: copiedLabel),
          SizedBox(width: 10 * s),
          GlassIconButton(
            icon: starred ? Icons.star_rounded : Icons.star_border_rounded,
            size: 48 * s,
            color: starred ? t.amber : null,
            onTap: onStar,
          ),
          SizedBox(width: 10 * s),
          GlassIconButton(
            icon: Icons.content_copy_rounded,
            size: 48 * s,
            onTap: onCopy,
          ),
        ],
      ),
    );
  }
}
