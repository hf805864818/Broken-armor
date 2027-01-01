import 'package:flutter/foundation.dart' show ChangeNotifier;
import 'package:flutter/widgets.dart' show BuildContext, InheritedNotifier;

/// 全局字号缩放（无第三方状态库，§14.2 依赖最小化）。
///
/// 只存一个倍率 `scale`：设置页滑块改它，`MaterialApp.builder` 把它换成
/// `MediaQuery.textScaler`，全站文字即时生效，不需要重启、不需要重启主题。
class FontScaleController extends ChangeNotifier {
  FontScaleController(double? stored) : _scale = _normalize(stored ?? def);

  /// 落盘键：`app_font_scale`，值是 double。
  static const String prefsKey = 'app_font_scale';

  static const double min = 0.85;
  static const double max = 1.40;
  static const double step = 0.05;
  /// 默认倍率 110%：v1.5 起正文基准字号上调一档（用户反馈「默认字体太小」）。
  /// 必须落在 `min + n * step` 网格上，否则 `_normalize` 会把它吸到相邻档，`isDefault` 失效。
  static const double def = 1.10;

  /// 滑块档数：0.85 → 1.40 每档 0.05，共 11 段。
  static int get divisions => ((max - min) / step).round();

  double _scale;

  double get scale => _scale;

  /// 1.10 → 110，显示用。
  int get percent => (_scale * 100).round();

  /// 是否为默认倍率（浮点容差比较）。
  bool get isDefault => (_scale - def).abs() < 0.0005;

  /// 夹到 [min, max] 再对齐到 step；NaN / Infinity 回默认值。
  static double _normalize(double raw) {
    if (raw.isNaN || raw.isInfinite) return def;
    final double clamped = raw.clamp(min, max).toDouble();
    final double snapped = min + ((clamped - min) / step).round() * step;
    final double fixed = double.parse(snapped.toStringAsFixed(4));
    return fixed.clamp(min, max).toDouble();
  }

  /// 滑块 / 按钮入口：值没变就不通知，避免无意义重建。
  void stepTo(double value) {
    final double next = _normalize(value);
    if (next == _scale) return;
    _scale = next;
    notifyListeners();
  }

  /// 恢复默认倍率（110%）。
  void reset() => stepTo(def);
}

/// `FontScaleScope.of(context).stepTo(1.15)`；`read` 取控制器但不等重建。
class FontScaleScope extends InheritedNotifier<FontScaleController> {
  const FontScaleScope({
    super.key,
    required FontScaleController controller,
    required super.child,
  }) : super(notifier: controller);

  static FontScaleController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<FontScaleScope>();
    assert(scope != null, 'FontScaleScope 未挂载');
    return scope!.notifier!;
  }

  static FontScaleController read(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<FontScaleScope>();
    assert(scope != null, 'FontScaleScope 未挂载');
    return scope!.notifier!;
  }
}
