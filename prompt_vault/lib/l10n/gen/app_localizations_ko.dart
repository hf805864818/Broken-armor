// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Korean (`ko`).
class AppL10nKo extends AppL10n {
  AppL10nKo([String locale = 'ko']) : super(locale);

  @override
  String get appTitle => '프롬프트 보관소';

  @override
  String get navHome => '홈';

  @override
  String get navNews => '소식';

  @override
  String get navFavorites => '즐겨찾기';

  @override
  String get navSettings => '설정';

  @override
  String get homeEyebrow => 'PROMPT VAULT';

  @override
  String get homeTitle => '프롬프트 보관소';

  @override
  String get homeSubtitle => '오프라인 · 네트워크 불필요 · 변수 입력';

  @override
  String get homeStatEntries => '항목';

  @override
  String get homeStatProviders => '제공사';

  @override
  String get homeStatSize => '코퍼스';

  @override
  String homeSynced(String when) {
    return '上次同步 $when';
  }

  @override
  String get homeSectionAll => '전체 항목';

  @override
  String get homeSectionRecent => '最近更新';

  @override
  String get homeSectionPinned => '置顶';

  @override
  String get homeSectionProviders => '提供方';

  @override
  String get homeSearchHint => '항목, 태그, 제공사 검색';

  @override
  String get newsTitle => '소식';

  @override
  String get newsSubtitle => '更新公告与社区讨论';

  @override
  String get newsOffline => '오프라인 · 로컬 캐시 표시';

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
  String get favoritesTitle => '즐겨찾기';

  @override
  String get favoritesAll => '全部';

  @override
  String get favoritesTags => '标签';

  @override
  String get favoritesRecent => '最近';

  @override
  String get favoritesPinned => '置顶';

  @override
  String get favoritesEmpty => '아직 즐겨찾기가 없습니다';

  @override
  String get settingsTitle => '설정';

  @override
  String get settingsExportConfig => '导出配置';

  @override
  String get settingsLanguage => '언어 / Language';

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
  String get detailCopy => '복사';

  @override
  String get detailCopied => '복사됨';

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
  String get languagePickerTitle => '언어';

  @override
  String get languagePickerSub => '界面语言，语料正文保持原文';

  @override
  String get languageSheetFootnote => '즉시 적용되며 시트는 열린 채로 유지됩니다.';

  @override
  String get commonCopied => '已复制';

  @override
  String get commonCancel => '취소';

  @override
  String get commonRetry => '다시 시도';

  @override
  String get commonDone => '완료';

  @override
  String get stateErrorTitle => '문제가 발생했습니다';

  @override
  String get stateEmpty => '아직 내용이 없습니다';

  @override
  String get settingsFontScale => '글자 크기';

  @override
  String get settingsFontScaleHint => '화면 전체 텍스트가 즉시 조정됩니다. 재시작 불필요';

  @override
  String get settingsFontScalePreview => '미리보기: 오프라인 열람 · 변수 입력 가능';

  @override
  String get settingsFontScaleReset => '기본값으로';

  @override
  String settingsFontScalePercent(int percent) {
    return '$percent%';
  }

  @override
  String get newsDetailLink => '자세히 보기';

  @override
  String get newsDetailOpen => '원문 열기';

  @override
  String get newsDetailNoLink => '이 소식에는 외부 링크가 없습니다';

  @override
  String get newsDetailNotFound => '이 소식은 더 이상 존재하지 않습니다';
}
