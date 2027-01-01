import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoPageTransitionsBuilder, CupertinoThemeData;
import 'package:material_ui/material_ui.dart';

import 'tokens.dart';
import 'typography.dart';

/// 主题装配：两套 ThemeData，只有令牌不同，结构零差异（§7.9）。
abstract final class AppTheme {
  static ThemeData dark() => _build(AppTokens.dark, Brightness.dark);
  static ThemeData light() => _build(AppTokens.light, Brightness.light);

  static ThemeData _build(AppTokens t, Brightness b) {
    final scheme = ColorScheme(
      brightness: b,
      primary: t.mint,
      onPrimary: t.isDark ? t.bg : Colors.white,
      primaryContainer: t.mintDeep,
      onPrimaryContainer: t.ink,
      secondary: t.violet,
      onSecondary: t.isDark ? t.bg : Colors.white,
      error: t.rose,
      onError: t.isDark ? t.bg : Colors.white,
      surface: t.bgSoft,
      onSurface: t.ink,
      surfaceContainerHighest: t.bgSoft,
      outline: t.line,
      outlineVariant: t.line,
    );

    TextStyle base(double size, FontWeight w) => TextStyle(
          fontSize: size,
          fontWeight: w,
          color: t.ink,
          fontFamilyFallback: kFontFallback,
        );

    final textTheme = TextTheme(
      displayLarge: base(48, FontWeight.w700),
      headlineLarge: base(34, FontWeight.w700),
      headlineMedium: base(26, FontWeight.w600),
      titleLarge: base(24, FontWeight.w600),
      titleMedium: base(22, FontWeight.w500),
      bodyLarge: base(22, FontWeight.w400),
      bodyMedium: base(19, FontWeight.w400),
      bodySmall: base(15, FontWeight.w400),
      labelLarge: base(17, FontWeight.w600),
      labelMedium: base(15, FontWeight.w600),
      labelSmall: base(13, FontWeight.w500),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: b,
      colorScheme: scheme,
      scaffoldBackgroundColor: t.bg,
      canvasColor: t.bg,
      dividerColor: t.line,
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      hoverColor: Colors.transparent,
      textTheme: textTheme,
      fontFamilyFallback: kFontFallback,
      extensions: <ThemeExtension<dynamic>>[t],
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: <TargetPlatform, PageTransitionsBuilder>{
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.android: CupertinoPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.windows: CupertinoPageTransitionsBuilder(),
        },
      ),
      cupertinoOverrideTheme: const CupertinoThemeData(
        applyThemeToAll: true,
      ),
    );
  }
}
