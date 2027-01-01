import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/l10n/locale_controller.dart';
import 'core/router.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_controller.dart';
import 'data/repository.dart';
import 'features/shell/root_shell.dart';
import 'l10n/gen/app_localizations.dart';

/// 应用根：三作用域（Locale / Theme / Repo）+ MaterialApp。
class App extends StatefulWidget {
  const App({
    super.key,
    required this.prefs,
    required this.localeController,
    required this.themeController,
    required this.repository,
  });

  final SharedPreferences prefs;
  final LocaleController localeController;
  final ThemeController themeController;
  final PromptRepository repository;

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  @override
  void initState() {
    super.initState();
    widget.localeController.addListener(_persistLocale);
  }

  @override
  void dispose() {
    widget.localeController.removeListener(_persistLocale);
    super.dispose();
  }

  /// 语言写盘：内存态已先改，写盘失败不回滚（与 LocaleController 约定一致）。
  void _persistLocale() {
    final String tag = widget.localeController.tag;
    unawaited(widget.prefs.setString(LocaleController.prefsKey, tag));
  }

  @override
  Widget build(BuildContext context) {
    return LocaleScope(
      controller: widget.localeController,
      child: ThemeScope(
        controller: widget.themeController,
        child: RepoScope(
          repo: widget.repository,
          child: Builder(
            builder: (BuildContext ctx) {
              final LocaleController locale = LocaleScope.of(ctx);
              final ThemeController theme = ThemeScope.of(ctx);
              return MaterialApp(
                title: 'Prompt Vault',
                debugShowCheckedModeBanner: false,
                theme: AppTheme.light(),
                darkTheme: AppTheme.dark(),
                themeMode: theme.mode,
                locale: locale.locale,
                supportedLocales: kSupportedLocales,
                // 不用 AppL10n.localizationsDelegates：生成文件引用
                // flutter_localizations 的 GlobalMaterialLocalizations，
                // 与 material_ui / cupertino_ui 的类型不是同一套。
                localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
                  AppL10n.delegate,
                  GlobalMaterialLocalizations.delegate,
                  GlobalCupertinoLocalizations.delegate,
                  GlobalWidgetsLocalizations.delegate,
                ],
                localeListResolutionCallback: (
                  List<Locale>? locales,
                  Iterable<Locale> supported,
                ) {
                  if (locales == null || locales.isEmpty) {
                    return supported.first;
                  }
                  return resolveLocale(locales.first);
                },
                onGenerateRoute: AppRouter.onGenerateRoute,
                home: const RootShell(),
              );
            },
          ),
        ),
      ),
    );
  }
}
