import 'package:material_ui/material_ui.dart';

import '../../core/theme/tokens.dart';
import '../../core/theme/typography.dart';
import '../../core/util/design_scale.dart';
import '../../data/models.dart';
import '../../data/repository.dart';
import '../../l10n/gen/app_localizations.dart';
import '../shell/root_shell.dart';
import 'widgets/channel_card.dart';
import 'widgets/news_card.dart';
import 'widgets/source_chip_bar.dart';

/// 动态页（屏 02）：频道条 → 离线提示 → 置顶公告 → 发版产物 → 新闻卡。
class NewsPage extends StatefulWidget {
  const NewsPage({super.key});

  @override
  State<NewsPage> createState() => _NewsPageState();
}

class _NewsPageState extends State<NewsPage> {
  String _channel = 'all';

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final s = context.s;
    final l = AppL10n.of(context);
    final repo = RepoScope.of(context);

    final items = _channel == 'all' ? repo.news : repo.newsByChannel(_channel);
    final pinned = items.where((NewsItem e) => e.pinned).toList(growable: false);
    final rest = items.where((NewsItem e) => !e.pinned).toList(growable: false);
    final unread = repo.totalUnread;

    return CustomScrollView(
      slivers: <Widget>[
          SliverToBoxAdapter(
            child: PageHeader(
              title: l.newsTitle,
              subtitle: l.newsSubtitle,
              accent: t.azure,
              trailing: unread > 0
                  ? Container(
                      padding: EdgeInsetsDirectional.symmetric(
                        horizontal: 12 * s,
                        vertical: 6 * s,
                      ),
                      decoration: BoxDecoration(
                        color: t.rose.withValues(alpha: t.isDark ? 0.18 : 0.14),
                        borderRadius: BorderRadius.circular(34 * s),
                      ),
                      child: Text(
                        l.newsUnread(unread),
                        style: AppType.note(s, t.rose),
                      ),
                    )
                  : null,
            ),
          ),
          SliverToBoxAdapter(
            child: SourceChipBar(
              channels: repo.channels,
              selected: _channel,
              onSelect: (String id) {
                setState(() => _channel = id);
                if (id != 'all') repo.markChannelRead(id);
              },
            ),
          ),
          const SliverToBoxAdapter(child: OfflineBanner()),
          for (final NewsItem p in pinned)
            SliverToBoxAdapter(child: ChannelCard(item: p)),
          const SliverToBoxAdapter(child: ReleaseAssetsCard(version: 'v1.3.0')),
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsetsDirectional.fromSTEB(40 * s, 22 * s, 40 * s, 12 * s),
              child: Text(
                _channel == 'all' ? l.homeSectionAll : l.newsTitle,
                style: AppType.h3(s, t.ink),
              ),
            ),
          ),
          if (rest.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsetsDirectional.symmetric(vertical: 40 * s),
                child: Center(
                  child: Text(l.stateEmpty, style: AppType.sub(s, t.dim2)),
                ),
              ),
            )
          else
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (BuildContext c, int i) => NewsCard(item: rest[i], index: i),
                childCount: rest.length,
              ),
            ),
        SliverToBoxAdapter(child: SizedBox(height: 190 * s)),
      ],
    );
  }
}
