// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Japanese (`ja`).
class AppL10nJa extends AppL10n {
  AppL10nJa([String locale = 'ja']) : super(locale);

  @override
  String get appTitle => 'プロンプト保管庫';

  @override
  String get navHome => 'ホーム';

  @override
  String get navNews => 'ニュース';

  @override
  String get navFavorites => 'お気に入り';

  @override
  String get navSettings => '設定';

  @override
  String get homeEyebrow => 'PROMPT VAULT';

  @override
  String get homeTitle => 'プロンプト保管庫';

  @override
  String get homeSubtitle => 'オフライン · 通信不要 · 変数を入力';

  @override
  String get homeStatEntries => '件';

  @override
  String get homeStatProviders => '提供元';

  @override
  String get homeStatSize => 'コーパス';

  @override
  String homeSynced(String when) {
    return '上次同步 $when';
  }

  @override
  String get homeSectionAll => 'すべての項目';

  @override
  String get homeSectionRecent => '最近更新';

  @override
  String get homeSectionPinned => '置顶';

  @override
  String get homeSectionProviders => '提供方';

  @override
  String get homeSearchHint => '項目・タグ・提供元を検索';

  @override
  String get newsTitle => 'ニュース';

  @override
  String get newsSubtitle => '更新公告与社区讨论';

  @override
  String get newsOffline => 'オフライン · ローカルキャッシュ';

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
  String get favoritesTitle => 'お気に入り';

  @override
  String get favoritesAll => '全部';

  @override
  String get favoritesTags => '标签';

  @override
  String get favoritesRecent => '最近';

  @override
  String get favoritesPinned => '置顶';

  @override
  String get favoritesEmpty => 'お気に入りはまだありません';

  @override
  String get settingsTitle => '設定';

  @override
  String get settingsExportConfig => '导出配置';

  @override
  String get settingsLanguage => '言語 / Language';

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
  String get detailCopy => 'コピー';

  @override
  String get detailCopied => 'コピー済み';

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
  String get languagePickerTitle => '言語';

  @override
  String get languagePickerSub => '界面语言，语料正文保持原文';

  @override
  String get languageSheetFootnote => '即時反映されます。シートは開いたままです。';

  @override
  String get commonCopied => '已复制';

  @override
  String get commonCancel => 'キャンセル';

  @override
  String get commonRetry => '再試行';

  @override
  String get commonDone => '完了';

  @override
  String get stateErrorTitle => 'エラーが発生しました';

  @override
  String get stateEmpty => 'まだ何もありません';

  @override
  String get settingsFontScale => '文字サイズ';

  @override
  String get settingsFontScaleHint => '全画面のテキストを即時に拡大・縮小します。再起動は不要です';

  @override
  String get settingsFontScalePreview => 'プレビュー：オフラインで閲覧可・変数入力可';

  @override
  String get settingsFontScaleReset => '既定値に戻す';

  @override
  String settingsFontScalePercent(int percent) {
    return '$percent%';
  }

  @override
  String get newsDetailLink => '詳細を見る';

  @override
  String get newsDetailOpen => '元の記事を開く';

  @override
  String get newsDetailNoLink => 'この投稿に外部リンクはありません';

  @override
  String get newsDetailNotFound => 'この投稿はもう存在しません';
}
