import 'package:material_ui/material_ui.dart';

import '../../core/motion/spring.dart';
import '../../core/theme/tokens.dart';
import '../../core/theme/typography.dart';
import '../../core/util/design_scale.dart';
import '../../data/models.dart';
import '../../data/repository.dart';
import '../../l10n/gen/app_localizations.dart';
import 'widgets/entry_tile.dart';
import 'widgets/home_header.dart';
import 'widgets/provider_chip_row.dart';
import 'widgets/stat_card.dart';

/// 首页（屏 01 / 09）：页头 → 统计卡 → 提供方胶囊 → 最近更新 → 全部条目。
/// 结构在深浅两套令牌下完全一致，只换颜色（§14.1）。
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String? _providerId;
  bool _syncing = false;

  Future<void> _sync() async {
    if (_syncing) return;
    setState(() => _syncing = true);
    // 真同步：#7 的定时抓取把语料写进 assets/corpus，这里重新读一遍清单。
    final repo = RepoScope.read(context);
    final bool ok = await repo.refreshCatalog();
    if (!mounted) return;
    setState(() => _syncing = false);
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('同步失败，继续使用本地语料')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final s = context.s;
    final l = AppL10n.of(context);
    final repo = RepoScope.of(context);

    // 胶囊计数与列表过滤同源：都用 providersLive（按真实条目聚合），
    // 这样「chip 上的数字 == 点它之后两个 Section 加起来的条数」。
    final live = repo.providersLive;
    String? selectedName;
    if (_providerId != null) {
      for (final PromptProvider p in live) {
        if (p.id == _providerId) {
          selectedName = p.name;
          break;
        }
      }
    }

    final recent = <PromptEntry>[
      for (final e in repo.recentEntries)
        if (selectedName == null || e.provider == selectedName) e,
    ];
    final all = <PromptEntry>[
      for (final e in repo.entries)
        if (selectedName == null || e.provider == selectedName) e,
    ];

    return CustomScrollView(
      physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
      slivers: <Widget>[
        SliverToBoxAdapter(
          child: HomeHeader(syncing: _syncing, onSync: _sync),
        ),
        SliverToBoxAdapter(
          child: StatCard(
            entries: repo.totalEntries,
            providers: repo.totalProviders,
            size: repo.corpusSize,
            lastSync: repo.lastSync,
            syncing: _syncing,
          ),
        ),
        SliverToBoxAdapter(child: SizedBox(height: 26 * s)),
        SliverToBoxAdapter(
          child: ProviderChipRow(
            providers: live,
            total: repo.totalEntries,
            selected: _providerId,
            onSelect: (String? id) => setState(() => _providerId = id),
          ),
        ),
        SliverToBoxAdapter(child: SizedBox(height: 30 * s)),
        SliverToBoxAdapter(
          child: SectionHeader(
            title: l.homeSectionRecent,
            trailing: '${recent.length}',
          ),
        ),
        SliverToBoxAdapter(child: SizedBox(height: 14 * s)),
        SliverList.builder(
          // 口径统一：Header 上的数字就是这里实际渲染的条数（之前 Header 报 6、只画 4 条）。
          itemCount: recent.length,
          itemBuilder: (BuildContext context, int i) {
            final e = recent[i];
            return StaggerIn(
              index: i,
              child: EntryTile(entry: e, index: i),
            );
          },
        ),
        SliverToBoxAdapter(child: SizedBox(height: 30 * s)),
        SliverToBoxAdapter(
          child: SectionHeader(
            title: l.homeSectionAll,
            trailing: '${all.length}',
          ),
        ),
        SliverToBoxAdapter(child: SizedBox(height: 14 * s)),
        SliverList.builder(
          itemCount: all.length,
          itemBuilder: (BuildContext context, int i) {
            final e = all[i];
            return StaggerIn(
              index: i,
              child: EntryTile(entry: e, index: i),
            );
          },
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsetsDirectional.only(top: 12 * s),
            child: Text(
              repo.corpusSize,
              textAlign: TextAlign.center,
              style: AppType.note(s, t.dim2),
            ),
          ),
        ),
        // 底栏 + 渐隐占位，避免最后一张卡被浮条压住。
        SliverToBoxAdapter(child: SizedBox(height: 190 * s)),
      ],
    );
  }
}
