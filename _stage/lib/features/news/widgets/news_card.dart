import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/router.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/theme/typography.dart';
import '../../../core/util/design_scale.dart';
import '../../../data/models.dart';
import '../../../glass/glass_card.dart';
import '../../../l10n/gen/app_localizations.dart';

/// 打开原文（外部浏览器）；失败静默，界面不报错。
Future<void> openNewsUrl(String url) async {
  if (url.isEmpty) return;
  final uri = Uri.tryParse(url);
  if (uri == null) return;
  try {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    // 语料里的 URL 可能不可达：保持界面不变。
  }
}

/// 新闻卡：按 channel 走 4 种版式（telegram / github / hn / reddit，§14.1 屏 02）。
class NewsCard extends StatelessWidget {
  const NewsCard({super.key, required this.item, this.index = 0});

  final NewsItem item;
  final int index;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final s = context.s;
    final l = AppL10n.of(context);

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

    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(40 * s, 0, 40 * s, 12 * s),
      child: GlassCard(
        radius: R.card * s,
        padding: EdgeInsets.all(20 * s),
        onTap: () => Navigator.of(context).pushNamed(AppRouter.newsItem(item.id)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                GlassBadge(icon: icon, color: accent, size: 50 * s),
                SizedBox(width: 14 * s),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          if (item.unread) ...<Widget>[
                            Container(
                              width: 7 * s,
                              height: 7 * s,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: t.mint,
                              ),
                            ),
                            SizedBox(width: 7 * s),
                          ],
                          Expanded(
                            child: Text(
                              item.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppType.cardTitle(s, t.ink),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 8 * s),
                      Text(
                        item.summary,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppType.sub(s, t.dim),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: 14 * s),
            Row(
              children: <Widget>[
                Text(item.timeAgo, style: AppType.note(s, t.dim2)),
                SizedBox(width: 10 * s),
                for (final tag in item.tags.take(2)) ...<Widget>[
                  _Pill(text: tag, color: accent),
                  SizedBox(width: 6 * s),
                ],
                const Spacer(),
                if (item.channel == 'hn' || item.channel == 'reddit') ...<Widget>[
                  ScorePill(score: item.score ?? 0),
                  SizedBox(width: 6 * s),
                  CommentPill(count: item.comments ?? 0),
                  SizedBox(width: 6 * s),
                ],
                Text(l.newsDetailLink, style: AppType.note(s, accent)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// `312 ▲`
class ScorePill extends StatelessWidget {
  const ScorePill({super.key, required this.score});

  final int score;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final s = context.s;

    return Container(
      padding: EdgeInsetsDirectional.symmetric(horizontal: 9 * s, vertical: 3 * s),
      decoration: BoxDecoration(
        color: t.amber.withValues(alpha: t.isDark ? 0.14 : 0.12),
        borderRadius: BorderRadius.circular(R.pill * s),
        border: Border.all(color: t.amber.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text('$score', style: AppType.monoSmall(s, t.amber)),
          SizedBox(width: 4 * s),
          Icon(Icons.arrow_drop_up_rounded, size: 16 * s, color: t.amber),
        ],
      ),
    );
  }
}

/// `84`
class CommentPill extends StatelessWidget {
  const CommentPill({super.key, required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final s = context.s;

    return Container(
      padding: EdgeInsetsDirectional.symmetric(horizontal: 9 * s, vertical: 3 * s),
      decoration: BoxDecoration(
        color: t.glassTint,
        borderRadius: BorderRadius.circular(R.pill * s),
        border: Border.all(color: t.line.withValues(alpha: 0.7)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(Icons.mode_comment_outlined, size: 14 * s, color: t.dim2),
          SizedBox(width: 4 * s),
          Text('$count', style: AppType.monoSmall(s, t.dim)),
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
      padding: EdgeInsetsDirectional.symmetric(horizontal: 8 * s, vertical: 2 * s),
      decoration: BoxDecoration(
        color: color.withValues(alpha: t.isDark ? 0.12 : 0.10),
        borderRadius: BorderRadius.circular(R.tile * s),
      ),
      child: Text(text, style: AppType.note(s, color)),
    );
  }
}
