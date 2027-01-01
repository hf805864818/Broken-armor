import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:shared_preferences/shared_preferences.dart';

/// 震动强度三档（开发文档 §14.1 屏 04「震动强度：轻 / 中 / 重」）。
enum HapticLevel {
  light('light', '轻'),
  medium('medium', '中等'),
  heavy('heavy', '重');

  const HapticLevel(this.id, this.label);

  /// 落盘用的稳定标识，不随界面语言变化。
  final String id;

  /// 界面展示名。
  final String label;

  /// 落盘字符串 → 档位；未知值 / 空值回落 [medium]。
  static HapticLevel parse(Object? raw) {
    for (final HapticLevel v in HapticLevel.values) {
      if (v.id == raw) return v;
    }
    return HapticLevel.medium;
  }
}

/// 按键震动的语义角色：决定按下去用哪一种手感（F-52 切 tab / F-53 搜索球）。
enum HapticRole { none, select, tap, confirm }

/// 全局触感反馈（F-56 总开关 + 三档强度）。
///
/// 单例而非 InheritedWidget：`Pressable` / `copyWithFeedback` 这类构件在很深的
/// build 里，逐个补作用域会逼着详情页、新闻页的测试 harness 也去挂一层；
/// 作用域缺失时静默降级成「无震动」，比断言崩掉更符合「反馈是增强，不是功能」。
class Haptics {
  Haptics._();

  /// 进程内唯一实例。
  static final Haptics instance = Haptics._();

  /// 落盘键：开关沿用 v1.4 的旧键，已升级用户不需要重新打开一次。
  static const String prefsEnabled = 'settings.haptic';

  /// 落盘键：震动强度，值是 [HapticLevel.id]。
  static const String prefsLevel = 'settings.haptic.level';

  SharedPreferences? _prefs;
  bool _enabled = true;
  HapticLevel _level = HapticLevel.medium;

  bool get enabled => _enabled;

  HapticLevel get level => _level;

  /// 接上落盘并读回；`null` 表示当前没有持久层（测试默认态，保持内存值）。
  void bind(SharedPreferences? prefs) {
    _prefs = prefs;
    if (prefs == null) return;
    _enabled = prefs.getBool(prefsEnabled) ?? true;
    _level = HapticLevel.parse(prefs.getString(prefsLevel));
  }

  void setEnabled(bool value) {
    _enabled = value;
    _prefs?.setBool(prefsEnabled, value);
  }

  void setLevel(HapticLevel value) {
    _level = value;
    _prefs?.setString(prefsLevel, value.id);
  }

  /// 导航 / 切 tab / 选中项：三档里最轻的一组，连点不吵。
  void select() {
    if (!_enabled) return;
    if (_level == HapticLevel.heavy) {
      HapticFeedback.lightImpact();
      return;
    }
    HapticFeedback.selectionClick();
  }

  /// 普通按键：搜索球、图标按钮、主按钮。默认档 = lightImpact（F-53）。
  void tap() {
    if (!_enabled) return;
    if (_level == HapticLevel.light) {
      HapticFeedback.selectionClick();
      return;
    }
    if (_level == HapticLevel.heavy) {
      HapticFeedback.mediumImpact();
      return;
    }
    HapticFeedback.lightImpact();
  }

  /// 确认类动作：复制成功、清缓存、清未读。
  void confirm() {
    if (!_enabled) return;
    if (_level == HapticLevel.light) {
      HapticFeedback.lightImpact();
      return;
    }
    if (_level == HapticLevel.heavy) {
      HapticFeedback.heavyImpact();
      return;
    }
    HapticFeedback.mediumImpact();
  }

  /// 回到默认态（测试隔离用）。
  @visibleForTesting
  void reset() {
    _prefs = null;
    _enabled = true;
    _level = HapticLevel.medium;
  }
}
