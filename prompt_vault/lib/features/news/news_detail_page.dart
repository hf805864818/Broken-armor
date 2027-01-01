import 'package:material_ui/material_ui.dart';

import '../../core/theme/tokens.dart';
import '../../core/theme/typography.dart';
import '../../core/util/design_scale.dart';
import '../../data/models.dart';
import '../../data/repository.dart';
import '../../glass/async_shell.dart';
import '../../glass/glass_card.dart';
import '../../glass/glass_chip.dart';
import '../../glass/sheet_scaffold.dart';
import '../../l10n/gen/app_localizations.dart';
import 'widgets/news_body.dart';
import 'widgets/news_card.dart';

/// 单条动态详情页：标题 + 摘要 + 标签 + 正文（正文内裸链接可直接点开）。
///
/// 独立路由页（`/newsitem/<id>`），不挂在 [RootShell] 里，所以自建 Scaffold。
class NewsDetailPage extends StatelessWidget {
  const NewsDetailPage({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final s = context.s;
    final l = AppL10n.of(context);
    final repo = RepoScope.of(context);

    // 不用 firstWhere + orElse：缺 id 时这里要返回「已不存在」态，而不是兜底造一条。
    NewsItem? found;
    for (final NewsItem n in repo.news) {
      if (n.id == id) {
        found = n;
        break;
      }
    }

    if (found == null) {
      return Scaffold(
        backgroundColor: t.bg,
        appBar: AppBar(backgroundColor: Colors.transparent, elevation: 0),
        body: AppErrorView(
          title: l.newsDetailNotFound,
          message: id,
          retryLabel: l.commonRetry,
          onRetry: () => Navigator.of(context).maybePop(),
        ),
      );
    }

    final NewsItem item = found;
    final double topInset = MediaQuery.paddingOf(context).top;
    final Color accent = switch (item.channel) {
      'telegram' => t.azure,
      'github' => t.violet,
      'hn' => t.amber,
      'reddit' => t.rose,
      _ => t.mint,
    };
    final IconData icon = switch (item.channel) {
      'telegram' => Icons.send_rounded,
      'github' => Icons.commit_rounded,
      'hn' => Icons.forum_rounded,
      'reddit' => Icons.chat_bubble_rounded,
      _ => Icons.article_rounded,
    };
    // 老数据没有 body：退回摘要，页脚照常显示外链状态。
    final String body = item.body.isEmpty ? item.summary : item.body;

    return Scaffold(
      backgroundColor: t.bg,
      body: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          AuroraBackdrop(
            seed: 23,
            child: CustomScrollView(
              slivers: <Widget>[
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsetsDirectional.fromSTEB(
                      40 * s,
                      96 * s,
                      40 * s,
                      0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            GlassBadge(icon: icon, color: accent, size: 40 * s),
                            SizedBox(width: 12 * s),
                            Text(
                              _channelName(repo.channels, item.channel),
                              style: AppType.tag(s, accent),
                            ),
                            SizedBox(width: 10 * s),
                            Text(item.timeAgo, style: AppType.note(s, t.dim2)),
                            if (item.pinned) ...<Widget>[
                              SizedBox(width: 8 * s),
                              Icon(
                                Icons.push_pin_rounded,
                                size: 14 * s,
                                color: accent,
                              ),
                            ],
                          ],
                        ),
                        SizedBox(height: 18 * s),
                        Text(item.title, style: AppType.h2(s, t.ink)),
                        SizedBox(height: 12 * s),
                        Text(item.summary, style: AppType.body(s, t.dim)),
                        if (item.tags.isNotEmpty) ...<Widget>[
                          SizedBox(height: 14 * s),
                          Wrap(
                            spacing: 8 * s,
                            runSpacing: 8 * s,
                            children: <Widget>[
                              for (final String tag in item.tags)
                                _Tag(text: tag, color: accent),
                            ],
                          ),
                        ],
                        SizedBox(height: 22 * s),
                        Container(
                          height: 1,
                          color: t.line.withValues(alpha: 0.6),
                        ),
                        SizedBox(height: 20 * s),
                        NewsBody(body: body),
                        SizedBox(height: 26 * s),
                        if (item.url.isEmpty)
                          Text(l.newsDetailNoLink, style: AppType.note(s, t.dim2))
                        else
                          GlassPillButton(
                            label: l.newsDetailOpen,
                            icon: Icons.open_in_new_rounded,
                            color: accent,
                            height: 48 * s,
                            onTap: () => openNewsUrl(item.url),
                          ),
                      ],
                    ),
                  ),
                ),
                SliverToBoxAdapter(child: SizedBox(height: 140 * s)),
              ],
            ),
          ),
          PositionedDirectional(
            top: 0,
            start: 0,
            end: 0,
            child: Padding(
              padding: EdgeInsetsDirectional.fromSTEB(
                24 * s,
                topInset + 10 * s,
                24 * s,
                0,
              ),
              child: Row(
                children: <Widget>[
                  GlassIconButton(
                    icon: Icons.arrow_back_rounded,
                    size: 48 * s,
                    onTap: () => Navigator.of(context).maybePop(),
                  ),
                  const Spacer(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 频道 id → 展示名；频道表里没有就退回 id 本身。
String _channelName(List<NewsChannel> channels, String id) {
  for (final NewsChannel c in channels) {
    if (c.id == id) return c.name;
  }
  return id;
}

class _Tag extends StatelessWidget {
  const _Tag({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final double s = context.s;
    return Container(
      padding: EdgeInsetsDirectional.symmetric(horizontal: 10 * s, vertical: 4 * s),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(R.tile * s),
        border: Border.all(color: color.withValues(alpha: 0.28)),
      ),
      child: Text(text, style: AppType.note(s, color)),
    );
  }
}
