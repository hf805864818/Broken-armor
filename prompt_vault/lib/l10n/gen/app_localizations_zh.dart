// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppL10nZh extends AppL10n {
  AppL10nZh([String locale = 'zh']) : super(locale);

  @override
  String get appTitle => '提示词库';

  @override
  String get navHome => '首页';

  @override
  String get navNews => '动态';

  @override
  String get navFavorites => '收藏';

  @override
  String get navSettings => '设置';

  @override
  String get homeEyebrow => 'PROMPT VAULT';

  @override
  String get homeTitle => '提示词库';

  @override
  String get homeSubtitle => '离线可读 · 无需联网 · 变量可填';

  @override
  String get homeStatEntries => '条目';

  @override
  String get homeStatProviders => '提供方';

  @override
  String get homeStatSize => '语料';

  @override
  String homeSynced(String when) {
    return '上次同步 $when';
  }

  @override
  String get homeSectionAll => '全部条目';

  @override
  String get homeSectionRecent => '最近更新';

  @override
  String get homeSectionPinned => '置顶';

  @override
  String get homeSectionProviders => '提供方';

  @override
  String get homeSearchHint => '搜索条目、标签、提供方';

  @override
  String get newsTitle => '动态';

  @override
  String get newsSubtitle => '更新公告与社区讨论';

  @override
  String get newsOffline => '离线模式 · 显示本地缓存';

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
  String get favoritesTitle => '收藏';

  @override
  String get favoritesAll => '全部';

  @override
  String get favoritesTags => '标签';

  @override
  String get favoritesRecent => '最近';

  @override
  String get favoritesPinned => '置顶';

  @override
  String get favoritesEmpty => '还没有收藏的条目';

  @override
  String get settingsTitle => '设置';

  @override
  String get settingsExportConfig => '导出配置';

  @override
  String get settingsLanguage => '语言 / Language';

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
  String get detailCopy => '复制';

  @override
  String get detailCopied => '已复制';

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
  String get languagePickerTitle => '语言';

  @override
  String get languagePickerSub => '界面语言，语料正文保持原文';

  @override
  String get languageSheetFootnote => '切换即时生效，弹层保持打开。';

  @override
  String get commonCopied => '已复制';

  @override
  String get commonCancel => '取消';

  @override
  String get commonRetry => '重试';

  @override
  String get commonDone => '完成';

  @override
  String get stateErrorTitle => '出错了';

  @override
  String get stateEmpty => '这里还没有内容';

  @override
  String get settingsFontScale => '字体大小';

  @override
  String get settingsFontScaleHint => '全站文字即时缩放，无需重启';

  @override
  String get settingsFontScalePreview => '预览：离线可读 · 变量可填';

  @override
  String get settingsFontScaleReset => '恢复默认';

  @override
  String settingsFontScalePercent(int percent) {
    return '$percent%';
  }

  @override
  String get newsDetailLink => '查看详情';

  @override
  String get newsDetailOpen => '打开原文';

  @override
  String get newsDetailNoLink => '本条动态没有外链';

  @override
  String get newsDetailNotFound => '这条动态已不存在';
}

/// The translations for Chinese, using the Han script (`zh_Hans`).
class AppL10nZhHans extends AppL10nZh {
  AppL10nZhHans() : super('zh_Hans');

  @override
  String get appTitle => '提示词库';

  @override
  String get navHome => '首页';

  @override
  String get navNews => '动态';

  @override
  String get navFavorites => '收藏';

  @override
  String get navSettings => '设置';

  @override
  String get homeEyebrow => 'PROMPT VAULT';

  @override
  String get homeTitle => '提示词库';

  @override
  String get homeSubtitle => '离线可读 · 无需联网 · 变量可填';

  @override
  String get homeStatEntries => '条目';

  @override
  String get homeStatProviders => '提供方';

  @override
  String get homeStatSize => '语料';

  @override
  String homeSynced(String when) {
    return '上次同步 $when';
  }

  @override
  String get homeSectionAll => '全部条目';

  @override
  String get homeSectionRecent => '最近更新';

  @override
  String get homeSectionPinned => '置顶';

  @override
  String get homeSectionProviders => '提供方';

  @override
  String get homeSearchHint => '搜索条目、标签、提供方';

  @override
  String get newsTitle => '动态';

  @override
  String get newsSubtitle => '更新公告与社区讨论';

  @override
  String get newsOffline => '离线模式 · 显示本地缓存';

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
  String get favoritesTitle => '收藏';

  @override
  String get favoritesAll => '全部';

  @override
  String get favoritesTags => '标签';

  @override
  String get favoritesRecent => '最近';

  @override
  String get favoritesPinned => '置顶';

  @override
  String get favoritesEmpty => '还没有收藏的条目';

  @override
  String get settingsTitle => '设置';

  @override
  String get settingsExportConfig => '导出配置';

  @override
  String get settingsLanguage => '语言 / Language';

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
  String get detailCopy => '复制';

  @override
  String get detailCopied => '已复制';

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
  String get languagePickerTitle => '语言';

  @override
  String get languagePickerSub => '界面语言，语料正文保持原文';

  @override
  String get languageSheetFootnote => '切换即时生效，弹层保持打开。';

  @override
  String get commonCopied => '已复制';

  @override
  String get commonCancel => '取消';

  @override
  String get commonRetry => '重试';

  @override
  String get commonDone => '完成';

  @override
  String get stateErrorTitle => '出错了';

  @override
  String get stateEmpty => '这里还没有内容';

  @override
  String get settingsFontScale => '字体大小';

  @override
  String get settingsFontScaleHint => '全站文字即时缩放，无需重启';

  @override
  String get settingsFontScalePreview => '预览：离线可读 · 变量可填';

  @override
  String get settingsFontScaleReset => '恢复默认';

  @override
  String settingsFontScalePercent(int percent) {
    return '$percent%';
  }

  @override
  String get newsDetailLink => '查看详情';

  @override
  String get newsDetailOpen => '打开原文';

  @override
  String get newsDetailNoLink => '本条动态没有外链';

  @override
  String get newsDetailNotFound => '这条动态已不存在';
}

/// The translations for Chinese, using the Han script (`zh_Hant`).
class AppL10nZhHant extends AppL10nZh {
  AppL10nZhHant() : super('zh_Hant');

  @override
  String get appTitle => '提示詞庫';

  @override
  String get navHome => '首頁';

  @override
  String get navNews => '動態';

  @override
  String get navFavorites => '收藏';

  @override
  String get navSettings => '設定';

  @override
  String get homeTitle => '提示詞庫';

  @override
  String get homeSubtitle => '離線可讀 · 無需聯網 · 變數可填';

  @override
  String get homeStatEntries => '條目';

  @override
  String get homeStatProviders => '提供方';

  @override
  String get homeStatSize => '語料';

  @override
  String get homeSectionAll => '全部條目';

  @override
  String get homeSearchHint => '搜尋條目、標籤、提供方';

  @override
  String get newsTitle => '動態';

  @override
  String get newsOffline => '離線模式 · 顯示本機快取';

  @override
  String get favoritesTitle => '收藏';

  @override
  String get favoritesEmpty => '還沒有收藏的條目';

  @override
  String get settingsTitle => '設定';

  @override
  String get settingsLanguage => '語言 / Language';

  @override
  String get detailCopy => '複製';

  @override
  String get detailCopied => '已複製';

  @override
  String get communityQqTapHint => '點按複製群號';

  @override
  String get languagePickerTitle => '語言';

  @override
  String get languageSheetFootnote => '切換即時生效，彈層保持開啟。';

  @override
  String get commonCancel => '取消';

  @override
  String get commonRetry => '重試';

  @override
  String get commonDone => '完成';

  @override
  String get stateErrorTitle => '出錯了';

  @override
  String get stateEmpty => '這裡還沒有內容';

  @override
  String get settingsFontScale => '字級大小';

  @override
  String get settingsFontScaleHint => '全站文字即時縮放，無需重新啟動';

  @override
  String get settingsFontScalePreview => '預覽：離線可讀 · 變數可填';

  @override
  String get settingsFontScaleReset => '恢復預設';

  @override
  String settingsFontScalePercent(int percent) {
    return '$percent%';
  }

  @override
  String get newsDetailLink => '查看詳情';

  @override
  String get newsDetailOpen => '開啟原文';

  @override
  String get newsDetailNoLink => '本則動態沒有外部連結';

  @override
  String get newsDetailNotFound => '這則動態已不存在';
}
