import 'package:material_ui/material_ui.dart';

/// 双主题设计令牌 —— 唯一真源（开发文档 §7.1）。
/// 任何页面、组件都只能通过 `context.tokens` 取色，`features/` 内禁止出现字面 Color。
@immutable
class AppTokens extends ThemeExtension<AppTokens> {
  const AppTokens({
    required this.isDark,
    required this.bg,
    required this.bgSoft,
    required this.ink,
    required this.inkSoft,
    required this.dim,
    required this.dim2,
    required this.line,
    required this.mint,
    required this.mintDeep,
    required this.mintHi,
    required this.violet,
    required this.amber,
    required this.azure,
    required this.rose,
    required this.teal,
    required this.glassTint,
    required this.glassTintDock,
    required this.border,
    required this.spec,
    required this.shadow,
    required this.liquidTint,
    required this.liquidRim,
    required this.liquidSpecTop,
    required this.liquidInner,
    required this.liquidSheen,
    required this.liquidGlow,
    required this.glowMint,
    required this.glowViolet,
    required this.glowAmber,
    required this.glowAzure,
    required this.blurCard,
    required this.blurDock,
  });

  final bool isDark;

  // 底色与文字
  final Color bg;
  final Color bgSoft;
  final Color ink;
  final Color inkSoft;
  final Color dim;
  final Color dim2;
  final Color line;

  // 强调色
  final Color mint;
  final Color mintDeep;
  final Color mintHi;
  final Color violet;
  final Color amber;
  final Color azure;
  final Color rose;
  final Color teal;

  // 玻璃层
  final Color glassTint;
  final Color glassTintDock;
  final Color border;
  final Color spec;
  final List<BoxShadow> shadow;

  // 液态玻璃层（v1.7 底栏）：低模糊 + 背景提饱和后的「活的」折射感。
  final Color liquidTint; // 玻璃膜本体
  final Color liquidRim; // 外缘 1.5px 亮边
  final Color liquidSpecTop; // 上缘扫光亮线
  final Color liquidInner; // 底部内阴影（厚度感）
  final Color liquidSheen; // 缓慢斜向扫光
  final Color liquidGlow; // 底部环境柔光

  // 极光柔光斑
  final Color glowMint;
  final Color glowViolet;
  final Color glowAmber;
  final Color glowAzure;

  // 模糊
  final double blurCard;
  final double blurDock;

  static const AppTokens dark = AppTokens(
    isDark: true,
    bg: Color(0xFF08090C),
    bgSoft: Color(0xFF0F1116),
    ink: Color(0xFFF3F4F8),
    inkSoft: Color(0xFFC8CCD6),
    dim: Color(0xFF8D919B),
    dim2: Color(0xFF636773),
    line: Color(0xFF32363F),
    mint: Color(0xFF3DDC84),
    mintDeep: Color(0xFF1A7E50),
    mintHi: Color(0xFF98FFC0),
    violet: Color(0xFF8070FF),
    amber: Color(0xFFFFB254),
    azure: Color(0xFF589EFF),
    rose: Color(0xFFFF6E86),
    teal: Color(0xFF40CEC8),
    glassTint: Color(0x0DFFFFFF), // 13/255
    glassTintDock: Color(0x12FFFFFF), // 18/255（v1.5 更透，透出极光底色）
    border: Color(0x30FFFFFF), // 48/255
    spec: Color(0x2EFFFFFF), // 46/255
    shadow: <BoxShadow>[
      BoxShadow(color: Color(0x73000000), blurRadius: 26, offset: Offset(0, 12)),
    ],
    liquidTint: Color(0x14FFFFFF), // 20/255：只加一层薄膜，别把底罩灰
    liquidRim: Color(0x8CFFFFFF), // 140/255
    liquidSpecTop: Color(0xB0FFFFFF), // 176/255
    liquidInner: Color(0x38000000), // 56/255
    liquidSheen: Color(0x22FFFFFF), // 34/255
    liquidGlow: Color(0x363DDC84), // 54/255
    glowMint: Color(0x363DDC84), // 54/255
    glowViolet: Color(0x308070FF), // 48/255
    glowAmber: Color(0x1AFFB254), // 26/255
    glowAzure: Color(0x1E589EFF), // 30/255
    blurCard: 16,
    blurDock: 14,
  );

  static const AppTokens light = AppTokens(
    isDark: false,
    bg: Color(0xFFF2F4F8),
    bgSoft: Color(0xFFFCFDFF),
    ink: Color(0xFF111318),
    inkSoft: Color(0xFF30343C),
    dim: Color(0xFF6C717C),
    dim2: Color(0xFF969BA6),
    line: Color(0xFFD6DAE3),
    mint: Color(0xFF10A860),
    mintDeep: Color(0xFF0A7842),
    mintHi: Color(0xFF067844),
    violet: Color(0xFF604EE2),
    amber: Color(0xFFCE8014),
    azure: Color(0xFF2476E2),
    rose: Color(0xFFD63E58),
    teal: Color(0xFF149C98),
    glassTint: Color(0xB8FFFFFF), // 150/255 + 34/255（§7.9①）
    glassTintDock: Color(0xBCFFFFFF), // 188/255（v1.5 更透，透出极光底色）
    border: Color(0xCCFFFFFF), // 225/255
    spec: Color(0x96FFFFFF), // 150/255
    shadow: <BoxShadow>[
      BoxShadow(color: Color(0x22111824), blurRadius: 22, offset: Offset(0, 10)),
    ],
    liquidTint: Color(0x66FFFFFF), // 102/255：从 188 降下来，底栏不再白糊
    liquidRim: Color(0xE6FFFFFF), // 230/255
    liquidSpecTop: Color(0xC8FFFFFF), // 200/255
    liquidInner: Color(0x1F111824), // 31/255
    liquidSheen: Color(0x40FFFFFF), // 64/255
    liquidGlow: Color(0x4010A860), // 64/255
    glowMint: Color(0x583DDC84), // 88/255
    glowViolet: Color(0x4C8070FF), // 76/255
    glowAmber: Color(0x3AFFB254), // 58/255
    glowAzure: Color(0x3E589EFF), // 62/255
    blurCard: 16,
    blurDock: 14,
  );

  @override
  AppTokens copyWith({
    bool? isDark,
    Color? bg,
    Color? bgSoft,
    Color? ink,
    Color? inkSoft,
    Color? dim,
    Color? dim2,
    Color? line,
    Color? mint,
    Color? mintDeep,
    Color? mintHi,
    Color? violet,
    Color? amber,
    Color? azure,
    Color? rose,
    Color? teal,
    Color? glassTint,
    Color? glassTintDock,
    Color? border,
    Color? spec,
    List<BoxShadow>? shadow,
    Color? liquidTint,
    Color? liquidRim,
    Color? liquidSpecTop,
    Color? liquidInner,
    Color? liquidSheen,
    Color? liquidGlow,
    Color? glowMint,
    Color? glowViolet,
    Color? glowAmber,
    Color? glowAzure,
    double? blurCard,
    double? blurDock,
  }) {
    return AppTokens(
      isDark: isDark ?? this.isDark,
      bg: bg ?? this.bg,
      bgSoft: bgSoft ?? this.bgSoft,
      ink: ink ?? this.ink,
      inkSoft: inkSoft ?? this.inkSoft,
      dim: dim ?? this.dim,
      dim2: dim2 ?? this.dim2,
      line: line ?? this.line,
      mint: mint ?? this.mint,
      mintDeep: mintDeep ?? this.mintDeep,
      mintHi: mintHi ?? this.mintHi,
      violet: violet ?? this.violet,
      amber: amber ?? this.amber,
      azure: azure ?? this.azure,
      rose: rose ?? this.rose,
      teal: teal ?? this.teal,
      glassTint: glassTint ?? this.glassTint,
      glassTintDock: glassTintDock ?? this.glassTintDock,
      border: border ?? this.border,
      spec: spec ?? this.spec,
      shadow: shadow ?? this.shadow,
      liquidTint: liquidTint ?? this.liquidTint,
      liquidRim: liquidRim ?? this.liquidRim,
      liquidSpecTop: liquidSpecTop ?? this.liquidSpecTop,
      liquidInner: liquidInner ?? this.liquidInner,
      liquidSheen: liquidSheen ?? this.liquidSheen,
      liquidGlow: liquidGlow ?? this.liquidGlow,
      glowMint: glowMint ?? this.glowMint,
      glowViolet: glowViolet ?? this.glowViolet,
      glowAmber: glowAmber ?? this.glowAmber,
      glowAzure: glowAzure ?? this.glowAzure,
      blurCard: blurCard ?? this.blurCard,
      blurDock: blurDock ?? this.blurDock,
    );
  }

  @override
  AppTokens lerp(ThemeExtension<AppTokens>? other, double t) {
    if (other is! AppTokens) return this;
    return AppTokens(
      isDark: t < 0.5 ? isDark : other.isDark,
      bg: Color.lerp(bg, other.bg, t)!,
      bgSoft: Color.lerp(bgSoft, other.bgSoft, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      inkSoft: Color.lerp(inkSoft, other.inkSoft, t)!,
      dim: Color.lerp(dim, other.dim, t)!,
      dim2: Color.lerp(dim2, other.dim2, t)!,
      line: Color.lerp(line, other.line, t)!,
      mint: Color.lerp(mint, other.mint, t)!,
      mintDeep: Color.lerp(mintDeep, other.mintDeep, t)!,
      mintHi: Color.lerp(mintHi, other.mintHi, t)!,
      violet: Color.lerp(violet, other.violet, t)!,
      amber: Color.lerp(amber, other.amber, t)!,
      azure: Color.lerp(azure, other.azure, t)!,
      rose: Color.lerp(rose, other.rose, t)!,
      teal: Color.lerp(teal, other.teal, t)!,
      glassTint: Color.lerp(glassTint, other.glassTint, t)!,
      glassTintDock: Color.lerp(glassTintDock, other.glassTintDock, t)!,
      border: Color.lerp(border, other.border, t)!,
      spec: Color.lerp(spec, other.spec, t)!,
      shadow: BoxShadow.lerpList(shadow, other.shadow, t) ?? shadow,
      liquidTint: Color.lerp(liquidTint, other.liquidTint, t)!,
      liquidRim: Color.lerp(liquidRim, other.liquidRim, t)!,
      liquidSpecTop: Color.lerp(liquidSpecTop, other.liquidSpecTop, t)!,
      liquidInner: Color.lerp(liquidInner, other.liquidInner, t)!,
      liquidSheen: Color.lerp(liquidSheen, other.liquidSheen, t)!,
      liquidGlow: Color.lerp(liquidGlow, other.liquidGlow, t)!,
      glowMint: Color.lerp(glowMint, other.glowMint, t)!,
      glowViolet: Color.lerp(glowViolet, other.glowViolet, t)!,
      glowAmber: Color.lerp(glowAmber, other.glowAmber, t)!,
      glowAzure: Color.lerp(glowAzure, other.glowAzure, t)!,
      blurCard: blurCard + (other.blurCard - blurCard) * t,
      blurDock: blurDock + (other.blurDock - blurDock) * t,
    );
  }
}

/// 设计稿圆角（900×1950 画布单位，落地时 × 缩放比 s）。
abstract final class R {
  static const double card = 26;
  static const double pill = 34;
  static const double dock = 48;
  static const double tile = 16;
  static const double orb = 56;
  static const double sheet = 44;
  static const double sheetInner = 20;
  static const double bar = 32;
}

/// 设计稿模糊半径（不随 s 缩放，模糊是物理量）。
abstract final class Blur {
  static const double card = 16;
  static const double dock = 14;
  static const double orb = 24;
  static const double sheet = 24;
  static const double scrim = 18;

  /// 液态玻璃：低 sigma 才透得出生动，14 以上整片糊成磨砂。
  static const double liquid = 7;
}

extension TokensX on BuildContext {
  AppTokens get tokens => Theme.of(this).extension<AppTokens>() ?? AppTokens.dark;
  bool get isDark => tokens.isDark;
}
