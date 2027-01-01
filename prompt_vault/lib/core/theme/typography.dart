import 'package:material_ui/material_ui.dart';

/// 字体 fallback（开发文档 §6.13.8）。不打包 CJK / KR / AR 字库，交给系统。
const List<String> kFontFallback = <String>[
  'Noto Sans SC',
  'Noto Sans TC',
  'Noto Sans KR',
  'Noto Sans Arabic',
  'Noto Color Emoji',
];

/// 等宽数字族（群号 / sha256 / 版本号 / 行号）。
const List<String> kMonoFallback = <String>[
  'SF Mono',
  'Menlo',
  'Roboto Mono',
  'Consolas',
  'Noto Sans Mono',
  'Noto Sans SC',
];

/// 排版标尺。数值单位是设计稿 px，调用方传入 `s` 完成缩放。
abstract final class AppType {
  /// 页面主标题 h1：48 / w700 / 行高 1.06 / 字距 -1.2
  static TextStyle h1(double s, Color c) => TextStyle(
        fontSize: 48 * s,
        height: 1.06,
        fontWeight: FontWeight.w700,
        letterSpacing: -1.2 * s,
        color: c,
        fontFamilyFallback: kFontFallback,
      );

  /// 弹层/详情标题 h2：34 / w700 / 1.12
  static TextStyle h2(double s, Color c) => TextStyle(
        fontSize: 34 * s,
        height: 1.12,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.6 * s,
        color: c,
        fontFamilyFallback: kFontFallback,
      );

  /// 区块标题 h3：26 / w600 / 1.2
  static TextStyle h3(double s, Color c) => TextStyle(
        fontSize: 26 * s,
        height: 1.2,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.3 * s,
        color: c,
        fontFamilyFallback: kFontFallback,
      );

  /// 卡片标题 24 / w600
  static TextStyle cardTitle(double s, Color c) => TextStyle(
        fontSize: 24 * s,
        height: 1.28,
        fontWeight: FontWeight.w600,
        color: c,
        fontFamilyFallback: kFontFallback,
      );

  /// 正文 22 / w400 / 1.55
  static TextStyle body(double s, Color c) => TextStyle(
        fontSize: 22 * s,
        height: 1.55,
        fontWeight: FontWeight.w400,
        color: c,
        fontFamilyFallback: kFontFallback,
      );

  /// 详情 markdown 正文 25 / 1.68
  static TextStyle prose(double s, Color c) => TextStyle(
        fontSize: 25 * s,
        height: 1.68,
        fontWeight: FontWeight.w400,
        color: c,
        fontFamilyFallback: kFontFallback,
      );

  /// 副行 19 / 1.5
  static TextStyle sub(double s, Color c) => TextStyle(
        fontSize: 19 * s,
        height: 1.5,
        fontWeight: FontWeight.w400,
        color: c,
        fontFamilyFallback: kFontFallback,
      );

  /// 说明文字 15 / 1.45
  static TextStyle note(double s, Color c) => TextStyle(
        fontSize: 15 * s,
        height: 1.45,
        fontWeight: FontWeight.w400,
        color: c,
        fontFamilyFallback: kFontFallback,
      );

  /// 胶囊/标签 17 / w600
  static TextStyle tag(double s, Color c) => TextStyle(
        fontSize: 17 * s,
        height: 1.2,
        fontWeight: FontWeight.w600,
        color: c,
        fontFamilyFallback: kFontFallback,
      );

  /// 等宽 20 / w500
  static TextStyle mono(double s, Color c) => TextStyle(
        fontSize: 20 * s,
        height: 1.35,
        fontWeight: FontWeight.w500,
        color: c,
        fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
        fontFamilyFallback: kMonoFallback,
      );

  /// 等宽小号 15
  static TextStyle monoSmall(double s, Color c) => TextStyle(
        fontSize: 15 * s,
        height: 1.35,
        fontWeight: FontWeight.w500,
        color: c,
        fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
        fontFamilyFallback: kMonoFallback,
      );

  /// 顶部小标签：`tracked('PROMPT VAULT', 16, dim, 2.8)`
  static TextStyle tracked(
    String _,
    double size,
    Color c,
    double letterSpacing, {
    FontWeight weight = FontWeight.w600,
  }) =>
      TextStyle(
        fontSize: size,
        height: 1.1,
        fontWeight: weight,
        letterSpacing: letterSpacing,
        color: c,
        fontFamilyFallback: kFontFallback,
      );
}

/// 便捷：按缩放比取 tracked 样式
TextStyle trackedStyle(double s, double size, Color c, double ls) =>
    AppType.tracked('', size * s, c, ls * s);
