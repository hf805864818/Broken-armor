// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppL10nDe extends AppL10n {
  AppL10nDe([String locale = 'de']) : super(locale);

  @override
  String get appTitle => 'Prompt-Tresor';

  @override
  String get navHome => 'Start';

  @override
  String get navNews => 'Neuigkeiten';

  @override
  String get navFavorites => 'Favoriten';

  @override
  String get navSettings => 'Einstellungen';

  @override
  String get homeEyebrow => 'PROMPT VAULT';

  @override
  String get homeTitle => 'Prompt-Tresor';

  @override
  String get homeSubtitle => 'Offline · Kein Netz · Variablen ausfüllen';

  @override
  String get homeStatEntries => 'Einträge';

  @override
  String get homeStatProviders => 'Anbieter';

  @override
  String get homeStatSize => 'Korpus';

  @override
  String homeSynced(String when) {
    return '上次同步 $when';
  }

  @override
  String get homeSectionAll => 'Alle Einträge';

  @override
  String get homeSectionRecent => '最近更新';

  @override
  String get homeSectionPinned => '置顶';

  @override
  String get homeSectionProviders => '提供方';

  @override
  String get homeSearchHint => 'Einträge, Tags, Anbieter suchen';

  @override
  String get newsTitle => 'Neuigkeiten';

  @override
  String get newsSubtitle => '更新公告与社区讨论';

  @override
  String get newsOffline => 'Offline · lokaler Cache';

  @override
  String newsUnread(int count) {
    return '$count 条未读';
  }

  @override
  String get newsReleaseAssets => '发版产物';

  @override
  String get newsReadMore => '阅读原文';

  @override
  String get newsComments => '评论';

  @override
  String get newsPoints => '分';

  @override
  String get favoritesTitle => 'Favoriten';

  @override
  String get favoritesAll => '全部';

  @override
  String get favoritesTags => '标签';

  @override
  String get favoritesRecent => '最近';

  @override
  String get favoritesPinned => '置顶';

  @override
  String get favoritesEmpty => 'Noch keine Favoriten';

  @override
  String get settingsTitle => 'Einstellungen';

  @override
  String get settingsExportConfig => '导出配置';

  @override
  String get settingsLanguage => 'Sprache / Language';

  @override
  String get settingsFontSize => '正文字号';

  @override
  String get settingsLineHeight => '正文行高';

  @override
  String get settingsThemeMode => '外观模式';

  @override
  String get appearanceFollowSystem => '跟随系统';

  @override
  String get appearanceLight => '浅色';

  @override
  String get appearanceDark => '深色';

  @override
  String get syncOnStart => '启动时同步';

  @override
  String get syncWifiOnly => '仅 Wi-Fi 下载';

  @override
  String get syncNow => '立即同步';

  @override
  String get settingsSources => '语料与同步';

  @override
  String get settingsNotify => '新闻通知';

  @override
  String settingsVersionLine(String version, int build) {
    return '$version (build $build)';
  }

  @override
  String get grpCorpus => '语料与同步';

  @override
  String get grpAppearance => '外观';

  @override
  String get grpHaptic => '交互与反馈';

  @override
  String get grpNews => '新闻';

  @override
  String get grpVersion => '版本与更新';

  @override
  String get grpCommunity => '社区与关于';

  @override
  String get grpPrivacy => '隐私';

  @override
  String get detailCopy => 'Kopieren';

  @override
  String get detailCopied => 'Kopiert';

  @override
  String get detailProvenance => '来源与校验';

  @override
  String detailVarCount(int count) {
    return '$count 个变量';
  }

  @override
  String get detailOriginalLanguage => '原文语言';

  @override
  String get varsSheetTitle => '填充变量';

  @override
  String get varsSheetSubtitle => '变量只在本机替换，不上传';

  @override
  String get varsLivePreview => '预览';

  @override
  String get varsCopyMode => '复制方式';

  @override
  String get varsRemember => '记住这些值（60 秒）';

  @override
  String get diffSheetTitle => '版本对比';

  @override
  String get diffSheetOnlyChanges => '仅看变更';

  @override
  String get communityJoinGroups => '加入交流群';

  @override
  String get communityJoinGroupsSub => '4 个';

  @override
  String get communityQqTapHint => '点按复制群号';

  @override
  String get communityQqCopyCta => '复制群号';

  @override
  String get communityQqCopied => '已复制';

  @override
  String get communityQqSheetNotice => '纯本地操作 · 不会打开任何应用';

  @override
  String get communityQqFootnote => '群号以本页为准，如遇失效请在仓库提 issue。';

  @override
  String get communityQqEmpty => '暂无可用群号';

  @override
  String get languagePickerTitle => 'Sprache';

  @override
  String get languagePickerSub => '界面语言，语料正文保持原文';

  @override
  String get languageSheetFootnote => 'Sofort wirksam; das Blatt bleibt offen.';

  @override
  String get commonCopied => '已复制';

  @override
  String get commonCancel => 'Abbrechen';

  @override
  String get commonRetry => 'Erneut versuchen';

  @override
  String get commonDone => 'Fertig';

  @override
  String get stateErrorTitle => 'Etwas ist schiefgelaufen';

  @override
  String get stateEmpty => 'Hier ist noch nichts';

  @override
  String get settingsFontScale => 'Schriftgröße';

  @override
  String get settingsFontScaleHint =>
      'Skaliert allen Text sofort, kein Neustart';

  @override
  String get settingsFontScalePreview =>
      'Vorschau: offline, Variablen ausfüllbar';

  @override
  String get settingsFontScaleReset => 'Zurücksetzen';

  @override
  String settingsFontScalePercent(int percent) {
    return '$percent%';
  }

  @override
  String get newsDetailLink => 'Details ansehen';

  @override
  String get newsDetailOpen => 'Original öffnen';

  @override
  String get newsDetailNoLink => 'Kein externer Link für diesen Beitrag';

  @override
  String get newsDetailNotFound => 'Dieser Beitrag existiert nicht mehr';
}
