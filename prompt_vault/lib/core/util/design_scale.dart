import 'package:material_ui/material_ui.dart';

/// 设计画布宽（逻辑像素）。取 iPhone 15 / 16 的屏宽。
const double kDesignWidth = 393.0;

/// 排版系数：画布缩放之后再乘一次，把设计稿字号落到手机的常用档位。
const double kDesignType = 0.72;

/// 缩放下限：平板三栏时字也不至于小到读不清。
const double kScaleMin = 0.62;

/// 缩放上限：大屏不再继续放大，避免撑爆版式。
const double kScaleMax = 1.0;

/// 设计稿 → 逻辑像素缩放。
///
/// 设计稿画在 393pt 的手机画布上。早先按 900pt 的平板画布等比压到手机，
/// 缩放比只剩 0.44，正文与图标全掉到十号上下，整屏像缩略图 ——
/// 这就是「整体看着太小巧」的根因。
///
/// 现在改按手机画布缩放，再乘排版系数：设计稿字号是按视觉稿的观感量的，
/// 一比一落到手机偏大，乘完系数后标题约 35、卡片标题约 17、正文约 16、
/// 标签约 12，正好是手机阅读的常用档位。用户设置里的字号倍率再叠一层。
///
/// 用法：取到缩放比之后，所有设计稿数值按同样的写法乘一次。
extension DesignScale on BuildContext {
  double get s => (MediaQuery.sizeOf(this).width / kDesignWidth * kDesignType)
      .clamp(kScaleMin, kScaleMax)
      .toDouble();

  /// 设计稿数值转逻辑像素
  double d(double designValue) => designValue * s;

  /// 最小可点区（44pt）
  double get minTap => 44.0;
}
