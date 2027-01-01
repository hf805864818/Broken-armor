import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/l10n/locale_controller.dart';
import 'core/motion/haptics.dart';
import 'core/theme/font_scale_controller.dart';
import 'core/theme/theme_controller.dart';
import 'data/repository.dart';
import 'features/update/update_gate.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final SharedPreferences prefs = await SharedPreferences.getInstance();
  final String? storedLocale = prefs.getString(LocaleController.prefsKey);
  final double? storedFontScale = prefs.getDouble(FontScaleController.prefsKey);

  // 触感反馈是全局单例：启动前接上落盘，首屏第一次按键就按用户的档位震。
  Haptics.instance.bind(prefs);

  // 启动更新检查上膛（需求 #11）：首帧后 RootShell 会静默查一次。
  UpdateGate.armed = true;

  // 语料：首帧就用真实清单（assets/corpus/manifest.json + 逐条 md 正文）。
  // 读不到（旧包、资源被裁）时保持 seed 快照，不阻塞首屏。
  final PromptRepository repository = PromptRepository();
  await repository.refreshCatalog();

  runApp(
    App(
      prefs: prefs,
      localeController: LocaleController(storedLocale),
      themeController: ThemeController(prefs),
      fontScaleController: FontScaleController(storedFontScale),
      repository: repository,
    ),
  );
}
