// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppL10nEn extends AppL10n {
  AppL10nEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Prompt Vault';

  @override
  String get navHome => 'Home';

  @override
  String get navNews => 'News';

  @override
  String get navFavorites => 'Favorites';

  @override
  String get navSettings => 'Settings';

  @override
  String get homeEyebrow => 'PROMPT VAULT';

  @override
  String get homeTitle => 'Prompt Vault';

  @override
  String get homeSubtitle => 'Offline · No network · Fill your variables';

  @override
  String get homeStatEntries => 'entries';

  @override
  String get homeStatProviders => 'providers';

  @override
  String get homeStatSize => 'corpus';

  @override
  String homeSynced(String when) {
    return 'Synced $when';
  }

  @override
  String get homeSectionAll => 'All entries';

  @override
  String get homeSectionRecent => 'Recently updated';

  @override
  String get homeSectionPinned => 'Pinned';

  @override
  String get homeSectionProviders => 'Providers';

  @override
  String get homeSearchHint => 'Search entries, tags, providers';

  @override
  String get newsTitle => 'News';

  @override
  String get newsSubtitle => 'Release notes and community talk';

  @override
  String get newsOffline => 'Offline · showing local cache';

  @override
  String newsUnread(int count) {
    return '$count unread';
  }

  @override
  String get newsReleaseAssets => 'Release assets';

  @override
  String get newsReadMore => 'Read more';

  @override
  String get newsComments => 'comments';

  @override
  String get newsPoints => 'pts';

  @override
  String get favoritesTitle => 'Favorites';

  @override
  String get favoritesAll => 'All';

  @override
  String get favoritesTags => 'Tags';

  @override
  String get favoritesRecent => 'Recent';

  @override
  String get favoritesPinned => 'Pinned';

  @override
  String get favoritesEmpty => 'Nothing starred yet';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsExportConfig => 'Export config';

  @override
  String get settingsLanguage => 'Language / 语言';

  @override
  String get settingsFontSize => 'Body size';

  @override
  String get settingsLineHeight => 'Line height';

  @override
  String get settingsThemeMode => 'Appearance';

  @override
  String get appearanceFollowSystem => 'System';

  @override
  String get appearanceLight => 'Light';

  @override
  String get appearanceDark => 'Dark';

  @override
  String get syncOnStart => 'Sync on launch';

  @override
  String get syncWifiOnly => 'Wi-Fi only';

  @override
  String get syncNow => 'Sync now';

  @override
  String get settingsSources => 'Corpus & sync';

  @override
  String get settingsNotify => 'News notifications';

  @override
  String settingsVersionLine(String version, int build) {
    return '$version (build $build)';
  }

  @override
  String get grpCorpus => 'Corpus & sync';

  @override
  String get grpAppearance => 'Appearance';

  @override
  String get grpHaptic => 'Interaction';

  @override
  String get grpNews => 'News';

  @override
  String get grpVersion => 'Version';

  @override
  String get grpCommunity => 'Community';

  @override
  String get grpPrivacy => 'Privacy';

  @override
  String get detailCopy => 'Copy';

  @override
  String get detailCopied => 'Copied';

  @override
  String get detailProvenance => 'Provenance & checksum';

  @override
  String detailVarCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count variables',
      one: '1 variable',
      zero: 'no variables',
    );
    return '$_temp0';
  }

  @override
  String get detailOriginalLanguage => 'Source language';

  @override
  String get varsSheetTitle => 'Fill variables';

  @override
  String get varsSheetSubtitle => 'Replaced on device only';

  @override
  String get varsLivePreview => 'Preview';

  @override
  String get varsCopyMode => 'Copy mode';

  @override
  String get varsRemember => 'Remember for 60s';

  @override
  String get diffSheetTitle => 'Compare versions';

  @override
  String get diffSheetOnlyChanges => 'Changes only';

  @override
  String get communityJoinGroups => 'Join the group';

  @override
  String get communityJoinGroupsSub => '4 groups';

  @override
  String get communityQqTapHint => 'Tap to copy the group number';

  @override
  String get communityQqCopyCta => 'Copy number';

  @override
  String get communityQqCopied => 'Copied';

  @override
  String get communityQqSheetNotice => 'Local only · opens nothing';

  @override
  String get communityQqFootnote =>
      'Numbers are authoritative here; file an issue if one dies.';

  @override
  String get communityQqEmpty => 'No group available';

  @override
  String get languagePickerTitle => 'Language';

  @override
  String get languagePickerSub => 'UI language; prompt bodies stay as written';

  @override
  String get languageSheetFootnote =>
      'Applies instantly; this sheet stays open.';

  @override
  String get commonCopied => 'Copied';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonRetry => 'Retry';

  @override
  String get commonDone => 'Done';

  @override
  String get stateErrorTitle => 'Something went wrong';

  @override
  String get stateEmpty => 'Nothing here yet';

  @override
  String get settingsFontScale => 'Font size';

  @override
  String get settingsFontScaleHint => 'Scales all text instantly, no restart';

  @override
  String get settingsFontScalePreview => 'Preview: offline, variables fillable';

  @override
  String get settingsFontScaleReset => 'Reset';

  @override
  String settingsFontScalePercent(int percent) {
    return '$percent%';
  }

  @override
  String get newsDetailLink => 'View details';

  @override
  String get newsDetailOpen => 'Open original';

  @override
  String get newsDetailNoLink => 'No external link for this post';

  @override
  String get newsDetailNotFound => 'This post no longer exists';
}
