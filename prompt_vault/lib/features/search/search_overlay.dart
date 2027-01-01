import 'dart:async';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../core/motion/spring.dart';
import '../../core/router.dart';
import '../../core/theme/tokens.dart';
import '../../core/theme/typography.dart';
import '../../core/util/design_scale.dart';
import '../../data/models.dart';
import '../../data/repository.dart';
import '../../glass/glass_chip.dart';
import '../../glass/glass_surface.dart';
import '../../l10n/gen/app_localizations.dart';
import 'widgets/highlight_text.dart';

/// 搜索浮层（屏 05）：模糊底 + 顶部玻璃面板 + 胶囊输入 + 结果高亮。
/// 不注册路由，挂在 RootShell 的 Stack 顶层。
class SearchOverlay extends StatefulWidget {
  const SearchOverlay({super.key, required this.onClose});

  final VoidCallback onClose;

  @override
  State<SearchOverlay> createState() => _SearchOverlayState();
}

enum _Scope { all, title, tag }

class _SearchOverlayState extends State<SearchOverlay> {
  final TextEditingController _ctl = TextEditingController();
  final FocusNode _focus = FocusNode();
  _Scope _scope = _Scope.all;
  String _q = '';
  int _elapsedMs = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.requestFocus();
    });
  }

  @override
  void dispose() {
    _ctl.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _onChanged(String v) {
    setState(() => _q = v);
  }

  List<SearchHit> _hits(PromptRepository repo) {
    final sw = Stopwatch()..start();
    var hits = repo.search(_q);
    if (_scope == _Scope.title) {
      hits = hits.where((SearchHit h) => h.titleRanges.isNotEmpty).toList();
    } else if (_scope == _Scope.tag) {
      hits = hits
          .where((SearchHit h) =>
              h.entry.tags.any((String t) => t.toLowerCase().contains(_q.toLowerCase())) ||
              h.entry.provider.toLowerCase().contains(_q.toLowerCase()))
          .toList();
    }
    sw.stop();
    _elapsedMs = sw.elapsedMilliseconds < 1 ? 0 : sw.elapsedMilliseconds;
    return hits;
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final s = context.s;
    final l = AppL10n.of(context);
    final repo = RepoScope.of(context);
    final hits = _hits(repo);
    final suggestions = repo.suggestions(_q);
    final topInset = MediaQuery.paddingOf(context).top;

    return Positioned.fill(
      child: _SwipeBack(
        onDismiss: widget.onClose,
        child: Stack(
          children: <Widget>[
          // 遮罩：点击空白关闭。
          Positioned.fill(
            child: GestureDetector(
              onTap: widget.onClose,
              child: ClipRect(
                child: BackdropFilter(
                  filter: ui.ImageFilter.blur(
                    sigmaX: Blur.scrim,
                    sigmaY: Blur.scrim,
                  ),
                  child: ColoredBox(color: t.bg.withValues(alpha: 0.62)),
                ),
              ),
            ),
          ),
          PositionedDirectional(
            start: 0,
            end: 0,
            top: 0,
            bottom: 0,
            child: Padding(
              padding: EdgeInsetsDirectional.fromSTEB(0, topInset + 20 * s, 0, 0),
              child: GlassSurface(
                radius: R.sheet * s,
                blur: Blur.sheet,
                tint: t.glassTint,
                borderColor: t.border,
                highlightSide: GlassHighlight.top,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Padding(
                      padding: EdgeInsetsDirectional.fromSTEB(40 * s, 26 * s, 40 * s, 0),
                      child: _Capsule(
                        controller: _ctl,
                        focus: _focus,
                        hint: l.homeSearchHint,
                        onChanged: _onChanged,
                        onClear: () {
                          _ctl.clear();
                          setState(() => _q = '');
                        },
                      ),
                    ),
                    SizedBox(height: 20 * s),
                    SizedBox(
                      height: 44 * s,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        clipBehavior: Clip.none,
                        padding: EdgeInsetsDirectional.fromSTEB(40 * s, 0, 40 * s, 0),
                        children: <Widget>[
                          _scopeChip(l.favoritesAll, _Scope.all, t.mint),
                          SizedBox(width: 10 * s),
                          _scopeChip('TITLE', _Scope.title, t.violet),
                          SizedBox(width: 10 * s),
                          _scopeChip('TAG', _Scope.tag, t.azure),
                        ],
                      ),
                    ),
                    SizedBox(height: 18 * s),
                    Padding(
                      padding: EdgeInsetsDirectional.fromSTEB(40 * s, 0, 40 * s, 0),
                      child: Row(
                        children: <Widget>[
                          Text(
                            'FTS5 · $_elapsedMs ms',
                            style: AppType.monoSmall(s, t.dim2),
                          ),
                          const Spacer(),
                          Text(
                            '${hits.length}',
                            style: AppType.note(s, t.dim2),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: 12 * s),
                    Expanded(
                      child: hits.isEmpty
                          ? _Empty(text: l.stateEmpty)
                          : ListView.separated(
                              padding: EdgeInsetsDirectional.fromSTEB(40 * s, 0, 40 * s, 40 * s),
                              itemCount: hits.length,
                              separatorBuilder: (BuildContext context, int i) =>
                                  SizedBox(height: 10 * s),
                              itemBuilder: (BuildContext context, int i) {
                                final hit = hits[i];
                                return _ResultCard(
                                  hit: hit,
                                  query: _q,
                                  onTap: () {
                                    widget.onClose();
                                    AppRouter.openEntry(context, hit.entry.slug);
                                  },
                                );
                              },
                            ),
                    ),
                    if (suggestions.isNotEmpty)
                      Padding(
                        padding: EdgeInsetsDirectional.fromSTEB(40 * s, 0, 40 * s, 24 * s),
                        child: Wrap(
                          spacing: 8 * s,
                          runSpacing: 8 * s,
                          children: <Widget>[
                            for (final sug in suggestions)
                              GlassChip(
                                label: sug,
                                height: 40 * s,
                                radius: R.pill * s,
                                icon: Icons.north_west_rounded,
                                color: t.dim2,
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          ],
        ),
      ),
    );
  }

  Widget _scopeChip(String label, _Scope scope, Color color) => GlassChip(
        label: label,
        height: 44 * context.s,
        radius: R.pill * context.s,
        color: color,
        selected: _scope == scope,
        onTap: () => setState(() => _scope = scope),
      );
}

class _Capsule extends StatelessWidget {
  const _Capsule({
    required this.controller,
    required this.focus,
    required this.hint,
    required this.onChanged,
    required this.onClear,
  });

  final TextEditingController controller;
  final FocusNode focus;
  final String hint;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final s = context.s;

    return AnimatedBuilder(
      animation: focus,
      builder: (BuildContext context, Widget? child) {
        final on = focus.hasFocus;
        return Container(
          height: 72 * s,
          padding: EdgeInsetsDirectional.symmetric(horizontal: 22 * s),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(R.pill * s),
            color: t.bgSoft.withValues(alpha: t.isDark ? 0.55 : 0.85),
            border: Border.all(
              color: on ? t.mint : t.line.withValues(alpha: 0.7),
              width: on ? 2 : 1,
            ),
          ),
          child: Row(
            children: <Widget>[
              Icon(Icons.search_rounded, size: 30 * s, color: on ? t.mint : t.dim2),
              SizedBox(width: 14 * s),
              Expanded(
                child: TextField(
                  controller: controller,
                  focusNode: focus,
                  onChanged: onChanged,
                  textInputAction: TextInputAction.search,
                  cursorColor: t.mint,
                  style: AppType.body(s, t.ink),
                  decoration: InputDecoration(
                    isDense: true,
                    border: InputBorder.none,
                    hintText: hint,
                    hintStyle: AppType.body(s, t.dim2),
                  ),
                ),
              ),
              if (controller.text.isNotEmpty)
                Pressable(
                  onTap: onClear,
                  child: Icon(Icons.cancel_rounded, size: 24 * s, color: t.dim2),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({required this.hit, required this.query, required this.onTap});

  final SearchHit hit;
  final String query;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final s = context.s;

    return GlassSurface(
      radius: R.card * s,
      padding: EdgeInsets.all(18 * s),
      tint: t.glassTint,
      borderColor: t.border,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          HighlightText(
            text: hit.entry.title,
            ranges: hit.titleRanges,
            style: AppType.cardTitle(s, t.ink),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          SizedBox(height: 6 * s),
          HighlightText(
            text: hit.entry.summary,
            ranges: hit.summaryRanges,
            style: AppType.sub(s, t.dim),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          SizedBox(height: 10 * s),
          Row(
            children: <Widget>[
              Text(hit.entry.provider, style: AppType.note(s, t.mint)),
              const Spacer(),
              Text(
                hit.score.toStringAsFixed(0),
                style: AppType.monoSmall(s, t.dim2),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final s = context.s;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(Icons.search_off_rounded, size: 52 * s, color: t.dim2),
          SizedBox(height: 12 * s),
          Text(text, style: AppType.sub(s, t.dim2)),
        ],
      ),
    );
  }
}

/// 右滑关闭：面板跟着手指位移，松手超过 28% 屏宽或快速甩出就退出，
/// 否则弹回原位。浮层不是路由，拿不到系统边缘返回，所以自己接手势。
class _SwipeBack extends StatefulWidget {
  const _SwipeBack({required this.onDismiss, required this.child});

  final VoidCallback onDismiss;
  final Widget child;

  @override
  State<_SwipeBack> createState() => _SwipeBackState();
}

class _SwipeBackState extends State<_SwipeBack> with SingleTickerProviderStateMixin {
  late final AnimationController _dx = AnimationController.unbounded(vsync: this);

  @override
  void dispose() {
    _dx.dispose();
    super.dispose();
  }

  void _onUpdate(DragUpdateDetails d) {
    final double next = _dx.value + d.delta.dx;
    _dx.value = next < 0 ? 0 : next;
  }

  void _onEnd(DragEndDetails d) {
    final double w = MediaQuery.sizeOf(context).width;
    if (_dx.value > w * 0.28 || d.velocity.pixelsPerSecond.dx > 700) {
      unawaited(
        _dx.animateTo(w, duration: Dur.dock, curve: Curves2.dock).whenComplete(() {
          if (mounted) widget.onDismiss();
        }),
      );
    } else {
      unawaited(_dx.animateTo(0, duration: Dur.dock, curve: Curves2.dock));
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragUpdate: _onUpdate,
      onHorizontalDragEnd: _onEnd,
      child: AnimatedBuilder(
        animation: _dx,
        builder: (BuildContext context, Widget? child) =>
            Transform.translate(offset: Offset(_dx.value, 0), child: child),
        child: widget.child,
      ),
    );
  }
}
