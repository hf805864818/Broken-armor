import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_de.dart';
import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_fr.dart';
import 'app_localizations_id.dart';
import 'app_localizations_ja.dart';
import 'app_localizations_ko.dart';
import 'app_localizations_ru.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppL10n
/// returned by `AppL10n.of(context)`.
///
/// Applications need to include `AppL10n.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'gen/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppL10n.localizationsDelegates,
///   supportedLocales: AppL10n.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppL10n.supportedLocales
/// property.
abstract class AppL10n {
  AppL10n(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppL10n of(BuildContext context) {
    return Localizations.of<AppL10n>(context, AppL10n)!;
  }

  static const LocalizationsDelegate<AppL10n> delegate = _AppL10nDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    ...GlobalMaterialLocalizations.delegates,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('de'),
    Locale('en'),
    Locale('es'),
    Locale('fr'),
    Locale('id'),
    Locale('ja'),
    Locale('ko'),
    Locale('ru'),
    Locale('zh'),
    Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans'),
    Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant')
  ];

  /// No description provided for @appTitle.
  ///
  /// In zh_Hans, this message translates to:
  /// **'提示词库'**
  String get appTitle;

  /// No description provided for @navHome.
  ///
  /// In zh_Hans, this message translates to:
  /// **'首页'**
  String get navHome;

  /// No description provided for @navNews.
  ///
  /// In zh_Hans, this message translates to:
  /// **'动态'**
  String get navNews;

  /// No description provided for @navFavorites.
  ///
  /// In zh_Hans, this message translates to:
  /// **'收藏'**
  String get navFavorites;

  /// No description provided for @navSettings.
  ///
  /// In zh_Hans, this message translates to:
  /// **'设置'**
  String get navSettings;

  /// No description provided for @homeEyebrow.
  ///
  /// In zh_Hans, this message translates to:
  /// **'PROMPT VAULT'**
  String get homeEyebrow;

  /// No description provided for @homeTitle.
  ///
  /// In zh_Hans, this message translates to:
  /// **'提示词库'**
  String get homeTitle;

  /// No description provided for @homeSubtitle.
  ///
  /// In zh_Hans, this message translates to:
  /// **'离线可读 · 无需联网 · 变量可填'**
  String get homeSubtitle;

  /// No description provided for @homeStatEntries.
  ///
  /// In zh_Hans, this message translates to:
  /// **'条目'**
  String get homeStatEntries;

  /// No description provided for @homeStatProviders.
  ///
  /// In zh_Hans, this message translates to:
  /// **'提供方'**
  String get homeStatProviders;

  /// No description provided for @homeStatSize.
  ///
  /// In zh_Hans, this message translates to:
  /// **'语料'**
  String get homeStatSize;

  /// No description provided for @homeSynced.
  ///
  /// In zh_Hans, this message translates to:
  /// **'上次同步 {when}'**
  String homeSynced(String when);

  /// No description provided for @homeSectionAll.
  ///
  /// In zh_Hans, this message translates to:
  /// **'全部条目'**
  String get homeSectionAll;

  /// No description provided for @homeSectionRecent.
  ///
  /// In zh_Hans, this message translates to:
  /// **'最近更新'**
  String get homeSectionRecent;

  /// No description provided for @homeSectionPinned.
  ///
  /// In zh_Hans, this message translates to:
  /// **'置顶'**
  String get homeSectionPinned;

  /// No description provided for @homeSectionProviders.
  ///
  /// In zh_Hans, this message translates to:
  /// **'提供方'**
  String get homeSectionProviders;

  /// No description provided for @homeSearchHint.
  ///
  /// In zh_Hans, this message translates to:
  /// **'搜索条目、标签、提供方'**
  String get homeSearchHint;

  /// No description provided for @newsTitle.
  ///
  /// In zh_Hans, this message translates to:
  /// **'动态'**
  String get newsTitle;

  /// No description provided for @newsSubtitle.
  ///
  /// In zh_Hans, this message translates to:
  /// **'更新公告与社区讨论'**
  String get newsSubtitle;

  /// No description provided for @newsOffline.
  ///
  /// In zh_Hans, this message translates to:
  /// **'离线模式 · 显示本地缓存'**
  String get newsOffline;

  /// No description provided for @newsUnread.
  ///
  /// In zh_Hans, this message translates to:
  /// **'{count} 条未读'**
  String newsUnread(int count);

  /// No description provided for @newsReleaseAssets.
  ///
  /// In zh_Hans, this message translates to:
  /// **'发版产物'**
  String get newsReleaseAssets;

  /// No description provided for @newsReadMore.
  ///
  /// In zh_Hans, this message translates to:
  /// **'阅读原文'**
  String get newsReadMore;

  /// No description provided for @newsComments.
  ///
  /// In zh_Hans, this message translates to:
  /// **'评论'**
  String get newsComments;

  /// No description provided for @newsPoints.
  ///
  /// In zh_Hans, this message translates to:
  /// **'分'**
  String get newsPoints;

  /// No description provided for @favoritesTitle.
  ///
  /// In zh_Hans, this message translates to:
  /// **'收藏'**
  String get favoritesTitle;

  /// No description provided for @favoritesAll.
  ///
  /// In zh_Hans, this message translates to:
  /// **'全部'**
  String get favoritesAll;

  /// No description provided for @favoritesTags.
  ///
  /// In zh_Hans, this message translates to:
  /// **'标签'**
  String get favoritesTags;

  /// No description provided for @favoritesRecent.
  ///
  /// In zh_Hans, this message translates to:
  /// **'最近'**
  String get favoritesRecent;

  /// No description provided for @favoritesPinned.
  ///
  /// In zh_Hans, this message translates to:
  /// **'置顶'**
  String get favoritesPinned;

  /// No description provided for @favoritesEmpty.
  ///
  /// In zh_Hans, this message translates to:
  /// **'还没有收藏的条目'**
  String get favoritesEmpty;

  /// No description provided for @settingsTitle.
  ///
  /// In zh_Hans, this message translates to:
  /// **'设置'**
  String get settingsTitle;

  /// No description provided for @settingsExportConfig.
  ///
  /// In zh_Hans, this message translates to:
  /// **'导出配置'**
  String get settingsExportConfig;

  /// No description provided for @settingsLanguage.
  ///
  /// In zh_Hans, this message translates to:
  /// **'语言 / Language'**
  String get settingsLanguage;

  /// No description provided for @settingsFontSize.
  ///
  /// In zh_Hans, this message translates to:
  /// **'正文字号'**
  String get settingsFontSize;

  /// No description provided for @settingsLineHeight.
  ///
  /// In zh_Hans, this message translates to:
  /// **'正文行高'**
  String get settingsLineHeight;

  /// No description provided for @settingsThemeMode.
  ///
  /// In zh_Hans, this message translates to:
  /// **'外观模式'**
  String get settingsThemeMode;

  /// No description provided for @appearanceFollowSystem.
  ///
  /// In zh_Hans, this message translates to:
  /// **'跟随系统'**
  String get appearanceFollowSystem;

  /// No description provided for @appearanceLight.
  ///
  /// In zh_Hans, this message translates to:
  /// **'浅色'**
  String get appearanceLight;

  /// No description provided for @appearanceDark.
  ///
  /// In zh_Hans, this message translates to:
  /// **'深色'**
  String get appearanceDark;

  /// No description provided for @syncOnStart.
  ///
  /// In zh_Hans, this message translates to:
  /// **'启动时同步'**
  String get syncOnStart;

  /// No description provided for @syncWifiOnly.
  ///
  /// In zh_Hans, this message translates to:
  /// **'仅 Wi-Fi 下载'**
  String get syncWifiOnly;

  /// No description provided for @syncNow.
  ///
  /// In zh_Hans, this message translates to:
  /// **'立即同步'**
  String get syncNow;

  /// No description provided for @settingsSources.
  ///
  /// In zh_Hans, this message translates to:
  /// **'语料与同步'**
  String get settingsSources;

  /// No description provided for @settingsNotify.
  ///
  /// In zh_Hans, this message translates to:
  /// **'新闻通知'**
  String get settingsNotify;

  /// No description provided for @settingsVersionLine.
  ///
  /// In zh_Hans, this message translates to:
  /// **'{version} (build {build})'**
  String settingsVersionLine(String version, int build);

  /// No description provided for @grpCorpus.
  ///
  /// In zh_Hans, this message translates to:
  /// **'语料与同步'**
  String get grpCorpus;

  /// No description provided for @grpAppearance.
  ///
  /// In zh_Hans, this message translates to:
  /// **'外观'**
  String get grpAppearance;

  /// No description provided for @grpHaptic.
  ///
  /// In zh_Hans, this message translates to:
  /// **'交互与反馈'**
  String get grpHaptic;

  /// No description provided for @grpNews.
  ///
  /// In zh_Hans, this message translates to:
  /// **'新闻'**
  String get grpNews;

  /// No description provided for @grpVersion.
  ///
  /// In zh_Hans, this message translates to:
  /// **'版本与更新'**
  String get grpVersion;

  /// No description provided for @grpCommunity.
  ///
  /// In zh_Hans, this message translates to:
  /// **'社区与关于'**
  String get grpCommunity;

  /// No description provided for @grpPrivacy.
  ///
  /// In zh_Hans, this message translates to:
  /// **'隐私'**
  String get grpPrivacy;

  /// No description provided for @detailCopy.
  ///
  /// In zh_Hans, this message translates to:
  /// **'复制'**
  String get detailCopy;

  /// No description provided for @detailCopied.
  ///
  /// In zh_Hans, this message translates to:
  /// **'已复制'**
  String get detailCopied;

  /// No description provided for @detailProvenance.
  ///
  /// In zh_Hans, this message translates to:
  /// **'来源与校验'**
  String get detailProvenance;

  /// No description provided for @detailVarCount.
  ///
  /// In zh_Hans, this message translates to:
  /// **'{count} 个变量'**
  String detailVarCount(int count);

  /// No description provided for @detailOriginalLanguage.
  ///
  /// In zh_Hans, this message translates to:
  /// **'原文语言'**
  String get detailOriginalLanguage;

  /// No description provided for @varsSheetTitle.
  ///
  /// In zh_Hans, this message translates to:
  /// **'填充变量'**
  String get varsSheetTitle;

  /// No description provided for @varsSheetSubtitle.
  ///
  /// In zh_Hans, this message translates to:
  /// **'变量只在本机替换，不上传'**
  String get varsSheetSubtitle;

  /// No description provided for @varsLivePreview.
  ///
  /// In zh_Hans, this message translates to:
  /// **'预览'**
  String get varsLivePreview;

  /// No description provided for @varsCopyMode.
  ///
  /// In zh_Hans, this message translates to:
  /// **'复制方式'**
  String get varsCopyMode;

  /// No description provided for @varsRemember.
  ///
  /// In zh_Hans, this message translates to:
  /// **'记住这些值（60 秒）'**
  String get varsRemember;

  /// No description provided for @diffSheetTitle.
  ///
  /// In zh_Hans, this message translates to:
  /// **'版本对比'**
  String get diffSheetTitle;

  /// No description provided for @diffSheetOnlyChanges.
  ///
  /// In zh_Hans, this message translates to:
  /// **'仅看变更'**
  String get diffSheetOnlyChanges;

  /// No description provided for @communityJoinGroups.
  ///
  /// In zh_Hans, this message translates to:
  /// **'加入交流群'**
  String get communityJoinGroups;

  /// No description provided for @communityJoinGroupsSub.
  ///
  /// In zh_Hans, this message translates to:
  /// **'4 个'**
  String get communityJoinGroupsSub;

  /// No description provided for @communityQqTapHint.
  ///
  /// In zh_Hans, this message translates to:
  /// **'点按复制群号'**
  String get communityQqTapHint;

  /// No description provided for @communityQqCopyCta.
  ///
  /// In zh_Hans, this message translates to:
  /// **'复制群号'**
  String get communityQqCopyCta;

  /// No description provided for @communityQqCopied.
  ///
  /// In zh_Hans, this message translates to:
  /// **'已复制'**
  String get communityQqCopied;

  /// No description provided for @communityQqSheetNotice.
  ///
  /// In zh_Hans, this message translates to:
  /// **'纯本地操作 · 不会打开任何应用'**
  String get communityQqSheetNotice;

  /// No description provided for @communityQqFootnote.
  ///
  /// In zh_Hans, this message translates to:
  /// **'群号以本页为准，如遇失效请在仓库提 issue。'**
  String get communityQqFootnote;

  /// No description provided for @communityQqEmpty.
  ///
  /// In zh_Hans, this message translates to:
  /// **'暂无可用群号'**
  String get communityQqEmpty;

  /// No description provided for @languagePickerTitle.
  ///
  /// In zh_Hans, this message translates to:
  /// **'语言'**
  String get languagePickerTitle;

  /// No description provided for @languagePickerSub.
  ///
  /// In zh_Hans, this message translates to:
  /// **'界面语言，语料正文保持原文'**
  String get languagePickerSub;

  /// No description provided for @languageSheetFootnote.
  ///
  /// In zh_Hans, this message translates to:
  /// **'切换即时生效，弹层保持打开。'**
  String get languageSheetFootnote;

  /// No description provided for @commonCopied.
  ///
  /// In zh_Hans, this message translates to:
  /// **'已复制'**
  String get commonCopied;

  /// No description provided for @commonCancel.
  ///
  /// In zh_Hans, this message translates to:
  /// **'取消'**
  String get commonCancel;

  /// No description provided for @commonRetry.
  ///
  /// In zh_Hans, this message translates to:
  /// **'重试'**
  String get commonRetry;

  /// No description provided for @commonDone.
  ///
  /// In zh_Hans, this message translates to:
  /// **'完成'**
  String get commonDone;

  /// No description provided for @stateErrorTitle.
  ///
  /// In zh_Hans, this message translates to:
  /// **'出错了'**
  String get stateErrorTitle;

  /// No description provided for @stateEmpty.
  ///
  /// In zh_Hans, this message translates to:
  /// **'这里还没有内容'**
  String get stateEmpty;

  /// No description provided for @settingsFontScale.
  ///
  /// In zh_Hans, this message translates to:
  /// **'字体大小'**
  String get settingsFontScale;

  /// No description provided for @settingsFontScaleHint.
  ///
  /// In zh_Hans, this message translates to:
  /// **'全站文字即时缩放，无需重启'**
  String get settingsFontScaleHint;

  /// No description provided for @settingsFontScalePreview.
  ///
  /// In zh_Hans, this message translates to:
  /// **'预览：离线可读 · 变量可填'**
  String get settingsFontScalePreview;

  /// No description provided for @settingsFontScaleReset.
  ///
  /// In zh_Hans, this message translates to:
  /// **'恢复默认'**
  String get settingsFontScaleReset;

  /// No description provided for @settingsFontScalePercent.
  ///
  /// In zh_Hans, this message translates to:
  /// **'{percent}%'**
  String settingsFontScalePercent(int percent);

  /// No description provided for @newsDetailLink.
  ///
  /// In zh_Hans, this message translates to:
  /// **'查看详情'**
  String get newsDetailLink;

  /// No description provided for @newsDetailOpen.
  ///
  /// In zh_Hans, this message translates to:
  /// **'打开原文'**
  String get newsDetailOpen;

  /// No description provided for @newsDetailNoLink.
  ///
  /// In zh_Hans, this message translates to:
  /// **'本条动态没有外链'**
  String get newsDetailNoLink;

  /// No description provided for @newsDetailNotFound.
  ///
  /// In zh_Hans, this message translates to:
  /// **'这条动态已不存在'**
  String get newsDetailNotFound;
}

class _AppL10nDelegate extends LocalizationsDelegate<AppL10n> {
  const _AppL10nDelegate();

  @override
  Future<AppL10n> load(Locale locale) {
    return SynchronousFuture<AppL10n>(lookupAppL10n(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>[
        'ar',
        'de',
        'en',
        'es',
        'fr',
        'id',
        'ja',
        'ko',
        'ru',
        'zh'
      ].contains(locale.languageCode);

  @override
  bool shouldReload(_AppL10nDelegate old) => false;
}

AppL10n lookupAppL10n(Locale locale) {
  // Lookup logic when language+script codes are specified.
  switch (locale.languageCode) {
    case 'zh':
      {
        switch (locale.scriptCode) {
          case 'Hans':
            return AppL10nZhHans();
          case 'Hant':
            return AppL10nZhHant();
        }
        break;
      }
  }

  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppL10nAr();
    case 'de':
      return AppL10nDe();
    case 'en':
      return AppL10nEn();
    case 'es':
      return AppL10nEs();
    case 'fr':
      return AppL10nFr();
    case 'id':
      return AppL10nId();
    case 'ja':
      return AppL10nJa();
    case 'ko':
      return AppL10nKo();
    case 'ru':
      return AppL10nRu();
    case 'zh':
      return AppL10nZh();
  }

  throw FlutterError(
      'AppL10n.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
