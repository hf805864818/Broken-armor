import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../core/l10n/locale_controller.dart';
import '../../../core/motion/spring.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/theme/typography.dart';
import '../../../core/util/design_scale.dart';
import '../../../glass/glass_chip.dart';
import '../../../glass/sheet_scaffold.dart';
import '../../../l10n/gen/app_localizations.dart';

/// 打开语言弹层（§14.1 屏 12）：切换即时生效，弹层保持打开。
Future<void> showLanguageSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (BuildContext ctx) => const LanguageSheet(),
  );
}

class LanguageSheet extends StatelessWidget {
  const LanguageSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final s = context.s;
    final l = AppL10n.of(context);
    // 订阅 LocaleScope：选中某项后同一帧内整层重建（弹层不关）。
    final locale = LocaleScope.of(context);

    return DraggableScrollableSheet(
      initialChildSize: 0.70,
      minChildSize: 0.50,
      maxChildSize: 0.92,
      expand: false,
      builder: (BuildContext ctx, ScrollController scroll) {
        return SheetScaffold(
          title: l.languagePickerTitle,
          subtitle: l.languagePickerSub,
          controller: scroll,
          footer: Row(
            children: <Widget>[
              Icon(Icons.bolt_rounded, size: 16 * s, color: t.mint),
              SizedBox(width: 8 * s),
              Expanded(
                child: Text(
                  l.languageSheetFootnote,
                  style: AppType.note(s, t.dim),
                ),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              for (final String tag in kLocalePickerOrder)
                LanguageOptionRow(
                  tag: tag,
                  selected: locale.tag == tag,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    LocaleScope.read(context).select(tag);
                  },
                ),
            ],
          ),
        );
      },
    );
  }
}

/// 单行语言项：首字母方块 + 自称 / 英文名 + 选中对勾。
class LanguageOptionRow extends StatelessWidget {
  const LanguageOptionRow({
    super.key,
    required this.tag,
    required this.selected,
    required this.onTap,
  });

  final String tag;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final s = context.s;

    final autonym = kLocaleAutonyms[tag] ?? tag;
    final english = kLocaleEnglishNames[tag] ?? tag;
    final initial = tag == kSystemLocaleTag
        ? '系'
        : (autonym.isEmpty ? '?' : autonym.characters.first);

    return Padding(
      padding: EdgeInsetsDirectional.only(top: 10 * s),
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: Dur.capsule,
          curve: Curves2.tab,
          height: 78 * s,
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
                size: 50 * s,
                color: selected ? t.mint : t.dim,
              ),
              SizedBox(width: 14 * s),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Text(
                      autonym,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppType.cardTitle(s, selected ? t.ink : t.inkSoft)
                          .copyWith(fontSize: 22 * s),
                    ),
                    SizedBox(height: 2 * s),
                    Text(
                      english,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppType.note(s, t.dim2),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 10 * s),
              CheckDot(selected: selected, size: 26 * s),
            ],
          ),
        ),
      ),
    );
  }
}
