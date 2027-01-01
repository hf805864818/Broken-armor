import 'package:material_ui/material_ui.dart';

import '../../core/motion/spring.dart';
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

/// 动态页（屏 02）：页头 → 频道条 → 离线提示 → 置顶公告 → 发版产物 → 新闻卡。
///
/// v1.7：页头 + 频道条 + 离线提示固定在上方，内容区换成 [PageView]，
/// 每页一个频道（第 0 页是「全部」，与 `repo.channels` 同序）；
/// 左右滑与点频道胶囊双向同步，切到非「全部」时顺手清未读。
class NewsPage extends StatefulWidget {
  const NewsPage({super.key});

  @override
  State<NewsPage> createState() => _NewsPageState();
}

class _NewsPageState extends State<NewsPage> {
  String _channel = 'all';

  late final PageController _pages = PageController(keepPage: true);

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  int _indexOf(List<NewsChannel> channels, String id) {
    final int i = channels.indexWhere((NewsChannel c) => c.id == id);
    return i < 0 ? 0 : i;
  }

  void _selectChannel(List<NewsChannel> channels, String id) {
    if (id != _channel) setState(() => _channel = id);
    if (id != 'all') RepoScope.read(context).markChannelRead(id);
    if (!_pages.hasClients) return;
    final int target = _indexOf(channels, id);
    final int current = (_pages.page ?? 0).round();
    if (current == target) return;
    _pages.animateToPage(target, duration: Dur.tab, curve: Curves2.tab);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final s = context.s;
    final l = AppL10n.of(context);
    final repo = RepoScope.of(context);

    final channels = repo.channels;
    final unread = repo.totalUnread;

    return Column(
      children: <Widget>[
        PageHeader(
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
        SourceChipBar(
          channels: channels,
          selected: _channel,
          onSelect: (String id) => _selectChannel(channels, id),
        ),
        const OfflineBanner(),
        SizedBox(height: 2 * s),
        Expanded(
          child: PageView.builder(
            controller: _pages,
            itemCount: channels.isEmpty ? 1 : channels.length,
            onPageChanged: (int i) {
              if (channels.isEmpty) return;
              final String id = channels[i].id;
              if (id == _channel) return;
              setState(() => _channel = id);
              if (id != 'all') repo.markChannelRead(id);
            },
            itemBuilder: (BuildContext context, int i) {
              final String id = channels.isEmpty ? 'all' : channels[i].id;
              return _NewsChannelView(channelId: id);
            },
          ),
        ),
      ],
    );
  }
}

/// 单频道内容：置顶公告 + 发版产物 + 分组标题 + 新闻卡。
class _NewsChannelView extends StatelessWidget {
  const _NewsChannelView({required this.channelId});

  final String channelId;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final s = context.s;
    final l = AppL10n.of(context);
    final repo = RepoScope.of(context);

    final items = channelId == 'all'
        ? repo.news
        : repo.newsByChannel(channelId);
    final pinned = <NewsItem>[
      for (final NewsItem e in items)
        if (e.pinned) e,
    ];
    final rest = <NewsItem>[
      for (final NewsItem e in items)
        if (!e.pinned) e,
    ];

    return CustomScrollView(
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      slivers: <Widget>[
        for (final NewsItem p in pinned)
          SliverToBoxAdapter(child: ChannelCard(item: p)),
        const SliverToBoxAdapter(child: ReleaseAssetsCard(version: 'v1.3.0')),
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsetsDirectional.fromSTEB(40 * s, 22 * s, 40 * s, 12 * s),
            child: Text(
              channelId == 'all' ? l.homeSectionAll : l.newsTitle,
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
