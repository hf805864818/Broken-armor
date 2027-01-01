// v1.5 详情页改动的回归测试：路由类型（右滑返回）、去返回键、内容不顶到刘海。
import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoPageRoute, GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:prompt_vault/core/l10n/locale_controller.dart';
import 'package:prompt_vault/core/router.dart';
import 'package:prompt_vault/core/theme/app_theme.dart';
import 'package:prompt_vault/core/theme/font_scale_controller.dart';
import 'package:prompt_vault/core/theme/theme_controller.dart';
import 'package:prompt_vault/data/models.dart';
import 'package:prompt_vault/data/repository.dart';
import 'package:prompt_vault/features/detail/detail_page.dart';
import 'package:prompt_vault/features/detail/widgets/provenance_row.dart';
import 'package:prompt_vault/l10n/gen/app_localizations.dart';

Widget _routeHarness({
  required String initialRoute,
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
            onGenerateRoute: AppRouter.onGenerateRoute,
            onGenerateInitialRoutes: (String name) => <Route<dynamic>>[
              AppRouter.onGenerateRoute(RouteSettings(name: name))!,
            ],
            initialRoute: initialRoute,
          ),
        ),
      ),
    ),
  );
}

void main() {
  group('详情路由', () {
    test('/entry 与 /newsitem 走 CupertinoPageRoute（自带边缘右滑返回）', () {
      final Route<dynamic>? entry = AppRouter.onGenerateRoute(
        const RouteSettings(name: '/entry/demo-slug'),
      );
      final Route<dynamic>? news = AppRouter.onGenerateRoute(
        const RouteSettings(name: '/newsitem/n1'),
      );

      expect(entry, isA<CupertinoPageRoute<dynamic>>());
      expect(news, isA<CupertinoPageRoute<dynamic>>());
    });

    test('四个 tab 仍是自绘转场，避免整屏横滑', () {
      for (final String tab in AppRouter.tabs) {
        final Route<dynamic>? route = AppRouter.onGenerateRoute(
          RouteSettings(name: tab),
        );
        expect(route, isA<PageRoute<dynamic>>());
        expect(route, isNot(isA<CupertinoPageRoute<dynamic>>()));
      }
    });

    test('空 slug / 空 id 回退到首页外壳', () {
      expect(
        AppRouter.onGenerateRoute(const RouteSettings(name: '/entry/')),
        isNot(isA<CupertinoPageRoute<dynamic>>()),
      );
      expect(
        AppRouter.onGenerateRoute(const RouteSettings(name: '/newsitem/')),
        isNot(isA<CupertinoPageRoute<dynamic>>()),
      );
    });
  });

  testWidgets('详情页：标题 / 来源卡渲染，且不再有左上返回键', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(900, 1950);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final PromptRepository repo = PromptRepository();
    final PromptEntry first = repo.entries.first;

    await tester.pumpWidget(
      _routeHarness(
        initialRoute: AppRouter.entry(first.slug),
        locale: LocaleController(null),
        theme: ThemeController(prefs),
        repo: repo,
        fontScale: FontScaleController(null),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.byType(DetailPage), findsOneWidget);
    expect(find.text(first.title), findsWidgets);
    expect(find.byType(ProvenanceRow), findsOneWidget);
    // v1.5：返回交给左边缘右滑手势，顶栏只剩收藏 / 复制。
    expect(find.byIcon(Icons.arrow_back_rounded), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('详情页：滚到最底也不抛布局异常', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(900, 1950);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final PromptRepository repo = PromptRepository();

    await tester.pumpWidget(
      _routeHarness(
        initialRoute: AppRouter.entry(repo.entries.first.slug),
        locale: LocaleController(null),
        theme: ThemeController(prefs),
        repo: repo,
        fontScale: FontScaleController(null),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -2600));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(tester.takeException(), isNull);
  });
}
