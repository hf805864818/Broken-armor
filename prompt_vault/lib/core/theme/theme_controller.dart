import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 主题模式控制器（替代 riverpod，§14.2 依赖最小化决定）。
class ThemeController extends ChangeNotifier {
  ThemeController(this._prefs) : _mode = _decode(_prefs.getString(_kKey));

  static const String _kKey = 'app_theme_mode';

  final SharedPreferences _prefs;
  ThemeMode _mode;

  ThemeMode get mode => _mode;

  String get tag => switch (_mode) {
        ThemeMode.system => 'system',
        ThemeMode.light => 'light',
        ThemeMode.dark => 'dark',
      };

  static ThemeMode _decode(String? raw) => switch (raw) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      };

  Future<void> select(ThemeMode next) async {
    if (next == _mode) return;
    _mode = next;
    notifyListeners();
    await _prefs.setString(_kKey, tag);
  }
}

/// 无第三方状态库的作用域：
/// `ThemeScope.of(context).select(ThemeMode.dark)`
class ThemeScope extends InheritedNotifier<ThemeController> {
  const ThemeScope({
    super.key,
    required ThemeController controller,
    required super.child,
  }) : super(notifier: controller);

  static ThemeController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<ThemeScope>();
    assert(scope != null, 'ThemeScope 未挂载');
    return scope!.notifier!;
  }

  static ThemeController read(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<ThemeScope>();
    assert(scope != null, 'ThemeScope 未挂载');
    return scope!.notifier!;
  }
}
