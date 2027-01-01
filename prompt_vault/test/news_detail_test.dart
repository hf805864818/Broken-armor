// 本轮新增能力的回归测试：全局字号、新闻详情路由、正文链接。
import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/gestures.dart' show TapGestureRecognizer;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:prompt_vault/app.dart';
import 'package:prompt_vault/core/l10n/locale_controller.dart';
import 'package:prompt_vault/core/router.dart';
import 'package:prompt_vault/core/theme/app_theme.dart';
import 'package:prompt_vault/core/theme/font_scale_controller.dart';
import 'package:prompt_vault/core/theme/theme_controller.dart';
import 'package:prompt_vault/data/models.dart';
import 'package:prompt_vault/data/repository.dart';
import 'package:prompt_vault/data/seed.dart';
import 'package:prompt_vault/features/news/news_detail_page.dart';
import 'package:prompt_vault/features/news/widgets/news_body.dart';
import 'package:prompt_vault/features/settings/settings_page.dart';
import 'package:prompt_vault/features/shell/root_shell.dart';
import 'package:prompt_vault/l10n/gen/app_localizations.dart';

/// 单页外挂四作用域 + 本地化（详情页 / 设置页共用）。
Widget _pageHarness(
  Widget page, {
  required LocaleController locale,
  required ThemeController theme,
  required PromptRepository repo,
  required FontScaleController fontScale,
}) {
  return LocaleScope(
    controller: locale,
    child: ThemeScope(
      controller: theme,
      child: FontScaleScope(
        controller: fontScale,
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
            home: Scaffold(body: page),
          ),
        ),
      ),
    ),
  );
}

void main() {
  group('FontScaleController', () {
    test('默认 1.00，档位 9 段', () {
      final c = FontScaleController(null);

      // v1.7：滑块默认回 100%（v1.5 的 10% 补偿已搬到排版层 kTypeBoost）。
      expect(c.scale, 1.0);
      expect(c.percent, 100);
      expect(c.isDefault, isTrue);
      expect(FontScaleController.divisions, 9);
    });

    test('越界夹取：0.1 → 0.85，2.0 → 1.30', () {
      expect(FontScaleController(0.1).scale, 0.85);
      expect(FontScaleController(2.0).scale, 1.30);
      expect(FontScaleController(0.1).isDefault, isFalse);
    });

    test('对齐到 0.05：1.03 → 1.05，1.26 → 1.25', () {
      expect(FontScaleController(1.03).scale, 1.05);
      expect(FontScaleController(1.26).scale, 1.25);
      expect(FontScaleController(1.26).percent, 125);
    });

    test('NaN / Infinity 回落默认值', () {
      expect(FontScaleController(double.nan).scale, 1.0);
      expect(FontScaleController(double.infinity).scale, 1.0);
    });

    test('stepTo 值变化才通知，reset 回 1.00', () {
      final c = FontScaleController(null);
      int hits = 0;
      c.addListener(() => hits++);

      c.stepTo(1.15);
      expect(c.scale, 1.15);
      expect(hits, 1);

      // 同档再设一次：不通知。
      c.stepTo(1.1501);
      expect(hits, 1);

      c.reset();
      expect(c.scale, 1.0);
      expect(hits, 2);
    });
  });

  test('路由常量与 NewsItem.body 默认值', () {
    expect(AppRouter.newsItem('n1'), '/newsitem/n1');
    expect(AppRouter.newsItemPrefix, '/newsitem/');

    const NewsItem n = NewsItem(
      id: 'x',
      channel: 'hn',
      title: 't',
      summary: 's',
    );
    expect(n.body, isEmpty);
    expect(n.url, isEmpty);
  });

  group('正文链接抽取', () {
    test('抽出裸链接并去重', () {
      final List<String> urls = extractNewsUrls(
        '见 https://a.b/c 与 https://a.b/c，还有 http://d.e/f。',
      );

      expect(urls, <String>['https://a.b/c', 'http://d.e/f']);
    });

    test('尾部英文标点回退', () {
      expect(extractNewsUrls('打开 https://a.b/c.'), <String>['https://a.b/c']);
      expect(extractNewsUrls('打开 https://a.b/c);'), <String>['https://a.b/c']);
    });

    test('种子 7 条动态都带正文，且正文里的链接可抽出', () {
      expect(seedNews.length, 7);
      for (final NewsItem n in seedNews) {
        expect(n.body, isNotEmpty, reason: '${n.id} 缺 body');
      }
      expect(extractNewsUrls(seedNews[0].body), contains('https://t.me/Aivbox'));
      expect(
        extractNewsUrls(seedNews[1].body),
        contains('https://github.com/vbox-Ai/Broken-armor/releases'),
      );
      // n5 的 url 为空，靠正文里的链接兜住。
      expect(seedNews[4].url, isEmpty);
      expect(extractNewsUrls(seedNews[4].body), contains('https://t.me/Aivbox'));
    });

    test('parseNewsBody 分出标题 / 列表 / 段落 / 代码块', () {
      final List<NewsBlock> blocks = parseNewsBody(
        '# 一级\n## 二级\n- 项一\n普通段落\n```\ncode line\n```\n',
      );

      expect(
        blocks.map((NewsBlock b) => b.kind).toList(),
        <NewsBlockKind>[
          NewsBlockKind.heading,
          NewsBlockKind.heading,
          NewsBlockKind.bullet,
          NewsBlockKind.paragraph,
          NewsBlockKind.code,
        ],
      );
      expect(blocks[0].level, 1);
      expect(blocks[1].level, 2);
      expect(blocks[2].text, '项一');
      expect(blocks[4].text, 'code line');
    });
  });

  testWidgets('NewsBody 渲染后存在带 recognizer 的可点链接', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(900, 1950);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final LocaleController locale = LocaleController(null);

    await tester.pumpWidget(
      _pageHarness(
        const NewsBody(body: '# 标题\n见 https://example.com/doc 。\n- 列表项'),
        locale: locale,
        theme: ThemeController(prefs),
        repo: PromptRepository(),
        fontScale: FontScaleController(null),
      ),
    );
    await tester.pump();

    bool tapped = false;
    for (final RichText rt in tester.widgetList<RichText>(find.byType(RichText))) {
      rt.text.visitChildren((InlineSpan span) {
        if (span is TextSpan && span.recognizer is TapGestureRecognizer) {
          tapped = true;
        }
        return true;
      });
    }
    expect(tapped, isTrue);
    expect(find.text('标题'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('App 层：改字号 → 写盘 + MediaQuery.textScaler 生效', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(900, 1950);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final FontScaleController fontScale = FontScaleController(
      prefs.getDouble(FontScaleController.prefsKey),
    );

    await tester.pumpWidget(
      App(
        prefs: prefs,
        localeController: LocaleController(null),
        themeController: ThemeController(prefs),
        fontScaleController: fontScale,
        repository: PromptRepository(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    TextScaler scaler() =>
        MediaQuery.textScalerOf(tester.element(find.byType(RootShell)));
    expect(scaler().scale(10), 10);

    fontScale.stepTo(1.2);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(prefs.getDouble(FontScaleController.prefsKey), 1.2);
    expect(scaler().scale(10), 12);
    expect(tester.takeException(), isNull);
  });

  testWidgets('设置页滑块回调直达控制器', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(900, 2600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final FontScaleController fontScale = FontScaleController(null);

    await tester.pumpWidget(
      _pageHarness(
        const SettingsPage(),
        locale: LocaleController(null),
        theme: ThemeController(prefs),
        repo: PromptRepository(),
        fontScale: fontScale,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    final Finder slider = find.byType(Slider);
    expect(slider, findsWidgets);
    expect(tester.widget<Slider>(slider.first).value, 1.0);
    expect(tester.widget<Slider>(slider.first).divisions, 9);

    tester.widget<Slider>(slider.first).onChanged!(1.15);
    await tester.pump();

    expect(fontScale.scale, 1.15);
    expect(fontScale.percent, 115);
    expect(tester.takeException(), isNull);
  });

  testWidgets('新闻卡点进详情页：/newsitem/n1', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(900, 1950);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final LocaleController locale = LocaleController(null);
    final ThemeController theme = ThemeController(prefs);
    final FontScaleController fontScale = FontScaleController(null);
    final PromptRepository repo = PromptRepository();

    await tester.pumpWidget(
      LocaleScope(
        controller: locale,
        child: ThemeScope(
          controller: theme,
          child: FontScaleScope(
            controller: fontScale,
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
                onGenerateRoute: AppRouter.onGenerateRoute,
                // 必须给初始路由生成器，否则默认先建 `/` 再建目标路由。
                onGenerateInitialRoutes: (String name) => <Route<dynamic>>[
                  AppRouter.onGenerateRoute(
                    RouteSettings(name: name),
                  )!,
                ],
                initialRoute: AppRouter.newsItem('n1'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(NewsDetailPage), findsOneWidget);
    expect(
      find.text('Prompt Vault v1.3.0 发布：12 语言 + 离线 FTS5'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('未知 id 走「已不存在」态', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(900, 1950);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SharedPreferences prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      _pageHarness(
        const NewsDetailPage(id: 'nope'),
        locale: LocaleController(null),
        theme: ThemeController(prefs),
        repo: PromptRepository(),
        fontScale: FontScaleController(null),
      ),
    );
    await tester.pump();

    expect(find.text('nope'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
