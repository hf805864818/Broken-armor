import 'package:material_ui/material_ui.dart';

/// 设计稿 → 逻辑像素缩放（开发文档 §14.6：画布 900 宽，按比例约束）。
/// 用法：`final s = context.s;` 之后所有设计稿数值写 `48 * s`。
extension DesignScale on BuildContext {
  double get s => MediaQuery.sizeOf(this).width / 900.0;

  /// 设计稿数值转逻辑像素
  double d(double designValue) => designValue * s;

  /// 最小可点区（44pt）
  double get minTap => 44.0;
}
