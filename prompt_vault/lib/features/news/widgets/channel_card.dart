import 'package:material_ui/material_ui.dart';

import '../../../core/router.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/theme/typography.dart';
import '../../../core/util/design_scale.dart';
import '../../../data/models.dart';
import '../../../glass/glass_card.dart';
import '../../../glass/glass_chip.dart';
import '../../../l10n/gen/app_localizations.dart';

/// 置顶公告卡：整块 mint 渐变边（§14.1 屏 02 pinned）。
///
/// v1.7：只留「图钉 + 置顶 + 时间 + 标题」，砍掉摘要和「阅读原文」按钮，
/// 整卡压到约一行半高度；点卡片直接进详情页，详情里再看摘要与原文链接。
class ChannelCard extends StatelessWidget {
  const ChannelCard({super.key, required this.item});

  final NewsItem item;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final s = context.s;
    final l = AppL10n.of(context);

    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(40 * s, 10 * s, 40 * s, 0),
      child: GlassCard(
        radius: R.card * s,
        padding: EdgeInsetsDirectional.fromSTEB(14 * s, 12 * s, 14 * s, 12 * s),
        borderColor: t.mint.withValues(alpha: 0.4),
        onTap: () => Navigator.of(context).pushNamed(AppRouter.newsItem(item.id)),
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: <Color>[
            t.mint.withValues(alpha: t.isDark ? 0.14 : 0.10),
            t.mint.withValues(alpha: 0.0),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(Icons.push_pin_rounded, size: 15 * s, color: t.mint),
                SizedBox(width: 6 * s),
                Text(
                  l.homeSectionPinned,
                  style: AppType.tag(s, t.mint).copyWith(fontSize: 15 * s),
                ),
                const Spacer(),
                Text(
                  item.timeAgo,
                  style: AppType.note(s, t.dim2).copyWith(fontSize: 14 * s),
                ),
              ],
            ),
            SizedBox(height: 7 * s),
            Text(
              item.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppType.cardTitle(s, t.ink).copyWith(fontSize: 21 * s),
            ),
          ],
        ),
      ),
    );
  }
}

/// 发版产物卡：v1.3.0 三平台产物名 + 复制（§14.1 屏 02）。
class ReleaseAssetsCard extends StatelessWidget {
  const ReleaseAssetsCard({super.key, required this.version});

  final String version;

  static const List<String> _assets = <String>[
    'prompt_vault_1.3.0_macos.dmg',
    'prompt_vault_1.3.0_windows.zip',
    'prompt_vault_1.3.0_linux.tar.gz',
  ];

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final s = context.s;
    final l = AppL10n.of(context);

    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(40 * s, 14 * s, 40 * s, 0),
      child: GlassCard(
        radius: R.card * s,
        padding: EdgeInsets.all(20 * s),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Text(l.newsReleaseAssets, style: AppType.cardTitle(s, t.ink)),
                SizedBox(width: 10 * s),
                Text(version, style: AppType.mono(s, t.violet)),
              ],
            ),
            SizedBox(height: 12 * s),
            for (final a in _assets) ...<Widget>[
              _AssetRow(name: a),
              SizedBox(height: 8 * s),
            ],
          ],
        ),
      ),
    );
  }
}

class _AssetRow extends StatefulWidget {
  const _AssetRow({required this.name});

  final String name;

  @override
  State<_AssetRow> createState() => _AssetRowState();
}

class _AssetRowState extends State<_AssetRow> {
  bool _copied = false;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final s = context.s;
    final l = AppL10n.of(context);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () async {
        await copyWithFeedback(
          context,
          text: widget.name,
          onState: (bool v) {
            if (mounted) setState(() => _copied = v);
          },
        );
      },
      child: Container(
        padding: EdgeInsetsDirectional.symmetric(horizontal: 14 * s, vertical: 11 * s),
        decoration: BoxDecoration(
          color: t.glassTint,
          borderRadius: BorderRadius.circular(R.tile * s),
          border: Border.all(
            color: _copied
                ? t.mint.withValues(alpha: 0.5)
                : t.line.withValues(alpha: 0.7),
          ),
        ),
        child: Row(
          children: <Widget>[
            Icon(Icons.archive_outlined, size: 18 * s, color: t.dim),
            SizedBox(width: 10 * s),
            Expanded(
              child: Text(
                widget.name,
                textDirection: TextDirection.ltr,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppType.monoSmall(s, t.inkSoft),
              ),
            ),
            SizedBox(width: 8 * s),
            CopiedPill(
              show: _copied,
              label: l.commonCopied,
              color: t.mint,
            ),
            if (!_copied)
              Icon(Icons.content_copy_rounded, size: 16 * s, color: t.dim2),
          ],
        ),
      ),
    );
  }
}
