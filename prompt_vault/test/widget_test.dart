// 自有冒烟测试：语料库纯内存行为 + 应用启动能挂上 4 tab 外壳。
// 模板生成的计数器测试已删除（MyApp 不存在）。

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:prompt_vault/app.dart';
import 'package:prompt_vault/core/l10n/locale_controller.dart';
import 'package:prompt_vault/core/theme/app_theme.dart';
import 'package:prompt_vault/core/theme/font_scale_controller.dart';
import 'package:prompt_vault/core/theme/theme_controller.dart';
import 'package:prompt_vault/core/util/diff.dart';
import 'package:prompt_vault/data/models.dart';
import 'package:prompt_vault/data/repository.dart';
import 'package:prompt_vault/features/settings/settings_page.dart';
import 'package:prompt_vault/features/shell/root_shell.dart';
import 'package:prompt_vault/glass/glass_chip.dart';
import 'package:prompt_vault/l10n/gen/app_localizations.dart';

/// 只挂设置页所需的三作用域 + 本地化，用来单独验证 SharedPreferences 往返。
Widget _settingsHarness({
  required LocaleController locale,
  required ThemeController theme,
  required PromptRepository repo,
  FontScaleController? fontScale,
}) {
  return LocaleScope(
    controller: locale,
    child: ThemeScope(
      controller: theme,
      child: FontScaleScope(
        controller: fontScale ?? FontScaleController(null),
        child: RepoScope(
          repo: repo,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            locale: locale.locale,
            supportedLocales: kSupportedLocales,
            localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
              AppL10n.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
            ],
            home: const Scaffold(body: SettingsPage()),
          ),
        ),
      ),
    ),
  );
}

void main() {
  group('PromptRepository', () {
    test('种子规模与统计口径一致', () {
      final repo = PromptRepository();
      expect(repo.entries.length, 16);
      // v1.5：统计口径改为真实条目（之前写死 184 / 32，与 16 条列表对不上）。
      expect(repo.totalEntries, repo.entries.length);
      final List<PromptProvider> live = repo.providersLive;
      expect(
        live.fold<int>(0, (int sum, PromptProvider p) => sum + p.count),
        repo.entries.length,
      );
      expect(repo.totalProviders, live.where((PromptProvider p) => p.count > 0).length);
      expect(repo.news.length, 6);
      expect(repo.channels.length, 5);
      expect(repo.allTags, isNotEmpty);
    });

    test('toggleStar 翻转单条并同步收藏列表', () {
      final repo = PromptRepository();
      final PromptEntry target = repo.entries.first;
      final bool before = target.starred;
      final int starsBefore = repo.starredEntries.length;

      repo.toggleStar(target.slug);

      expect(repo.bySlug(target.slug)!.starred, !before);
      expect(repo.starredEntries.length, before ? starsBefore - 1 : starsBefore + 1);
    });

    test('togglePin 翻转置顶且 pinnedEntries 跟随', () {
      final repo = PromptRepository();
      final PromptEntry target = repo.entries.last;
      final bool before = target.pinned;

      repo.togglePin(target.slug);

      expect(repo.bySlug(target.slug)!.pinned, !before);
      expect(
        repo.pinnedEntries.any((PromptEntry e) => e.slug == target.slug),
        !before,
      );
    });

    test('filterByTag 只留带该标签的条目', () {
      final repo = PromptRepository();
      final String tag = repo.allTags.first;

      final List<PromptEntry> hits = repo.filterByTag(tag);

      expect(hits, isNotEmpty);
      expect(hits.every((PromptEntry e) => e.tags.contains(tag)), isTrue);
      expect(repo.filterByTag(null).length, repo.entries.length);
    });

    test('search 命中标题关键词且按 slug 可回溯', () {
      final repo = PromptRepository();
      final PromptEntry target = repo.entries.first;
      final String needle = target.title.length >= 4
          ? target.title.substring(0, 4)
          : target.title;

      final List<SearchHit> hits = repo.search(needle);

      expect(hits, isNotEmpty);
      expect(hits.first.entry.title, isNotEmpty);
      expect(hits.any((SearchHit h) => h.entry.slug == target.slug), isTrue);
      expect(repo.search('   ').length, lessThanOrEqualTo(6));
    });

    test('markChannelRead 清零该频道未读', () {
      final repo = PromptRepository();
      final NewsChannel withUnread =
          repo.channels.firstWhere((NewsChannel c) => c.unread > 0);

      repo.markChannelRead(withUnread.id);

      expect(
        repo.channels.firstWhere((NewsChannel c) => c.id == withUnread.id).unread,
        0,
      );
    });

    test('bySlug 对未知 slug 返回 null', () {
      expect(PromptRepository().bySlug('no-such-entry'), isNull);
    });
  });

  group('diffLines', () {
    test('单行改动统计为 1 增 1 删', () {
      final DiffResult r = diffLines('a\nb\nc', 'a\nB\nc');

      expect(r.isEmpty, isFalse);
      expect(r.stat.added, 1);
      expect(r.stat.removed, 1);
      expect(r.lines.any((DiffLine l) => l.isAdd), isTrue);
      expect(r.lines.any((DiffLine l) => l.isRemove), isTrue);
    });

    test('文本相同没有差异', () {
      final DiffResult r = diffLines('x\ny', 'x\ny');

      expect(r.isEmpty, isTrue);
      expect(r.stat.added, 0);
      expect(r.stat.removed, 0);
    });
  });

  testWidgets('App 启动后挂上 4 tab 外壳', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(900, 1950);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SharedPreferences prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      App(
        prefs: prefs,
        localeController: LocaleController(
          prefs.getString(LocaleController.prefsKey),
        ),
        themeController: ThemeController(prefs),
        fontScaleController: FontScaleController(
          prefs.getDouble(FontScaleController.prefsKey),
        ),
        repository: PromptRepository(),
      ),
    );

    // 首帧 + 入场动画走完两拍，不要求 settle（页面含循环动效）。
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(RootShell), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('设置页 5 项开关从 SharedPreferences 读回并写盘', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(900, 1950);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    // 预置：同步开=关、动效=off；其余三键未写过，应回落默认 true。
    SharedPreferences.setMockInitialValues(<String, Object>{
      'settings.syncOnStart': false,
      'settings.motion': 'off',
    });
    final SharedPreferences prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      _settingsHarness(
        locale: LocaleController(prefs.getString(LocaleController.prefsKey)),
        theme: ThemeController(prefs),
        repo: PromptRepository(),
      ),
    );
    // initState 里的 _restore 是异步的：两拍 + 一个带时长帧让 getInstance 与 setState 落地。
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    final Finder toggles = find.byType(GlassToggle);
    expect(toggles, findsNWidgets(4));
    // 顺序：同步开 / 仅 Wi-Fi / 按键震动 / 消息提醒。
    expect(tester.widget<GlassToggle>(toggles.at(0)).value, isFalse); // 读回 false
    expect(tester.widget<GlassToggle>(toggles.at(1)).value, isTrue); // 默认 true
    expect(tester.widget<GlassToggle>(toggles.at(2)).value, isTrue); // 默认 true
    expect(tester.widget<GlassToggle>(toggles.at(3)).value, isTrue); // 默认 true

    // 拨动按键震动 → 内存翻转 + 写盘。
    await tester.ensureVisible(toggles.at(2));
    await tester.pump();
    await tester.tap(toggles.at(2));
    await tester.pump();
    expect(tester.widget<GlassToggle>(toggles.at(2)).value, isFalse);
    expect(prefs.getBool('settings.haptic'), isFalse);

    // 动效强度 off 已读回，切到「柔和」→ 写盘 soft。
    expect(prefs.getString('settings.motion'), 'off');
    final Finder soft = find.text('柔和');
    await tester.ensureVisible(soft);
    await tester.pump();
    await tester.tap(soft);
    await tester.pump();
    expect(prefs.getString('settings.motion'), 'soft');
    expect(tester.takeException(), isNull);
  });

  testWidgets('语言与主题各写各的盘，键不互相覆盖', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(900, 1950);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final LocaleController locale = LocaleController(
      prefs.getString(LocaleController.prefsKey),
    );
    final ThemeController theme = ThemeController(prefs);

    await tester.pumpWidget(
      App(
        prefs: prefs,
        localeController: locale,
        themeController: theme,
        fontScaleController: FontScaleController(
          prefs.getDouble(FontScaleController.prefsKey),
        ),
        repository: PromptRepository(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    // 主题：控制器自己写盘（app_theme_mode）
    await theme.select(ThemeMode.light);
    await tester.pump();
    expect(theme.tag, 'light');
    expect(prefs.getString('app_theme_mode'), 'light');

    // 语言：控制器只改内存，App 监听后写盘（app_locale）
    expect(prefs.getString(LocaleController.prefsKey), isNull);
    locale.select('en');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(locale.tag, 'en');
    expect(prefs.getString(LocaleController.prefsKey), 'en');
    expect(prefs.getString('app_theme_mode'), 'light'); // 未被语言写盘覆盖
    expect(tester.takeException(), isNull);
  });
}
