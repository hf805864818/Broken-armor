import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/widgets.dart';

/// 多语言控制器（开发文档 §6.13.5，riverpod 版改写为 ChangeNotifier）。
const List<Locale> kSupportedLocales = <Locale>[
  Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans'),
  Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
  Locale('en'),
  Locale('ja'),
  Locale('ko'),
  Locale('es'),
  Locale('fr'),
  Locale('de'),
  Locale('ru'),
  Locale('ar'),
  Locale('id'),
];

const String kDefaultLocaleTag = 'zh-Hans';
const String kSystemLocaleTag = 'system';

/// 自称表：写死，不进 ARB（§6.13.2 注），同时是合法 tag 白名单。
const Map<String, String> kLocaleAutonyms = <String, String>{
  kSystemLocaleTag: '跟随系统',
  'zh-Hans': '简体中文',
  'zh-Hant': '繁體中文',
  'en': 'English',
  'ja': '日本語',
  'ko': '한국어',
  'es': 'Español',
  'fr': 'Français',
  'de': 'Deutsch',
  'ru': 'Русский',
  'ar': 'العربية',
  'id': 'Bahasa Indonesia',
};

/// 英文名（语言弹层副行用，§11 12-language-sheet）
const Map<String, String> kLocaleEnglishNames = <String, String>{
  kSystemLocaleTag: 'System',
  'zh-Hans': 'Simplified Chinese',
  'zh-Hant': 'Traditional Chinese',
  'en': 'English',
  'ja': 'Japanese',
  'ko': 'Korean',
  'es': 'Spanish',
  'fr': 'French',
  'de': 'German',
  'ru': 'Russian',
  'ar': 'Arabic',
  'id': 'Indonesian',
};

/// 语言弹层顺序（12 项，含「跟随系统」）。
const List<String> kLocalePickerOrder = <String>[
  kSystemLocaleTag,
  'zh-Hans',
  'zh-Hant',
  'en',
  'ja',
  'ko',
  'es',
  'fr',
  'de',
  'ru',
  'ar',
  'id',
];

/// tag → Locale。`Locale('zh','Hans')` 第二参是 countryCode，所以 script 走 fromSubtags。
Locale localeFromTag(String tag) {
  final parts = tag.split('-');
  if (parts.length == 1) return Locale(parts[0]);
  return parts[1].length == 4
      ? Locale.fromSubtags(languageCode: parts[0], scriptCode: parts[1])
      : Locale(parts[0], parts[1]);
}

/// 系统 locale → 支持列表；永不返回 null。
Locale resolveLocale(Locale system) {
  if (system.languageCode == 'zh') {
    final hant = system.scriptCode == 'Hant' ||
        const <String>{'TW', 'HK', 'MO'}.contains(system.countryCode);
    return hant
        ? const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant')
        : const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans');
  }
  for (final s in kSupportedLocales) {
    if (s.languageCode == system.languageCode) return s;
  }
  return kSupportedLocales.first;
}

class LocaleController extends ChangeNotifier {
  LocaleController(String? stored) : _tag = _normalize(stored);

  static const String prefsKey = 'app_locale';

  String _tag;

  static String _normalize(String? raw) {
    if (raw == null || raw.isEmpty) return kDefaultLocaleTag; // 默认中文
    return kLocaleAutonyms.containsKey(raw) ? raw : kDefaultLocaleTag;
  }

  /// 'system' | 'zh-Hans' | 'en' | ...
  String get tag => _tag;
  String get autonym => kLocaleAutonyms[_tag]!;

  /// 传给 MaterialApp.locale；null = 跟随系统
  Locale? get locale => _tag == kSystemLocaleTag ? null : localeFromTag(_tag);

  /// 当前生效 locale（跟随系统时给解析结果）
  Locale get effective => locale ?? resolveLocale(PlatformDispatcher.instance.locale);

  bool get isRtl => effective.languageCode == 'ar';

  void select(String tag) {
    final next = _normalize(tag);
    if (next == _tag) return;
    _tag = next;
    notifyListeners(); // 先改内存态 → UI 立即重建，写盘失败不回滚
  }
}

/// `LocaleScope.of(context).select('en')`
class LocaleScope extends InheritedNotifier<LocaleController> {
  const LocaleScope({
    super.key,
    required LocaleController controller,
    required super.child,
  }) : super(notifier: controller);

  static LocaleController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<LocaleScope>();
    assert(scope != null, 'LocaleScope 未挂载');
    return scope!.notifier!;
  }

  static LocaleController read(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<LocaleScope>();
    assert(scope != null, 'LocaleScope 未挂载');
    return scope!.notifier!;
  }
}
