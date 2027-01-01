import 'package:material_ui/material_ui.dart';

import '../../../core/motion/haptics.dart';
import '../../../core/motion/spring.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/theme/typography.dart';
import '../../../core/translate/translator.dart';
import '../../../core/util/design_scale.dart';
import '../../../glass/glass_chip.dart';
import '../../../glass/sheet_scaffold.dart';

/// 打开「翻译语言」弹层：选中即生效，弹层保持打开。
///
/// [onChanged] 给设置页刷新行尾读数用（弹层自己订阅 controller 重建）。
Future<void> showTranslateSheet(
  BuildContext context, {
  VoidCallback? onChanged,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (BuildContext ctx) => TranslateSheet(onChanged: onChanged),
  );
}

/// 翻译目标语言选择（v1.8）。
class TranslateSheet extends StatelessWidget {
  const TranslateSheet({super.key, this.onChanged});

  final VoidCallback? onChanged;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final s = context.s;
    final TranslationController tc = TranslationController.instance;

    return DraggableScrollableSheet(
      initialChildSize: 0.70,
      minChildSize: 0.50,
      maxChildSize: 0.92,
      expand: false,
      builder: (BuildContext ctx, ScrollController scroll) {
        return SheetScaffold(
          title: '翻译语言',
          subtitle: '详情页右上角翻译键使用的目标语言',
          controller: scroll,
          footer: Row(
            children: <Widget>[
              Icon(Icons.translate_rounded, size: 16 * s, color: t.mint),
              SizedBox(width: 8 * s),
              Expanded(
                child: Text(
                  '选中即生效；译文按段缓存，同一篇再打开不再走网络。',
                  style: AppType.note(s, t.dim),
                ),
              ),
            ],
          ),
          child: AnimatedBuilder(
            animation: tc,
            builder: (BuildContext ctx2, Widget? _) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  for (final TranslateLang lang in kTranslateLangs)
                    _TranslateRow(
                      lang: lang,
                      selected: tc.langCode == lang.code,
                      onTap: () async {
                        Haptics.instance.select();
                        await tc.select(lang);
                        onChanged?.call();
                      },
                    ),
                ],
              );
            },
          ),
        );
      },
    );
  }
}

/// 单行：首字方块 + 自称 / 英文名 + 选中对勾（与语言弹层同构）。
class _TranslateRow extends StatelessWidget {
  const _TranslateRow({
    required this.lang,
    required this.selected,
    required this.onTap,
  });

  final TranslateLang lang;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final s = context.s;
    final String initial =
        lang.autonym.isEmpty ? '?' : lang.autonym.characters.first;

    return Padding(
      padding: EdgeInsetsDirectional.only(top: 10 * s),
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: Dur.capsule,
          curve: Curves2.tab,
          height: 72 * s,
          padding: EdgeInsetsDirectional.symmetric(horizontal: 16 * s),
          decoration: BoxDecoration(
            color: selected
                ? t.mint.withValues(alpha: t.isDark ? 0.10 : 0.08)
                : t.glassTint,
            borderRadius: BorderRadius.circular(R.tile * s),
            border: Border.all(
              color: selected
                  ? t.mint.withValues(alpha: 0.55)
                  : t.line.withValues(alpha: 0.45),
            ),
          ),
          child: Row(
            children: <Widget>[
              LeadTile(
                text: initial,
                size: 46 * s,
                color: selected ? t.mint : t.dim,
              ),
              SizedBox(width: 14 * s),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Text(
                      lang.autonym,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppType.cardTitle(s, selected ? t.ink : t.inkSoft)
                          .copyWith(fontSize: 21 * s),
                    ),
                    SizedBox(height: 2 * s),
                    Text(
                      lang.english,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppType.note(s, t.dim2),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 10 * s),
              CheckDot(selected: selected, size: 24 * s),
            ],
          ),
        ),
      ),
    );
  }
}
