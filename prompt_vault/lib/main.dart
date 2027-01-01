import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/l10n/locale_controller.dart';
import 'core/theme/font_scale_controller.dart';
import 'core/theme/theme_controller.dart';
import 'data/repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final SharedPreferences prefs = await SharedPreferences.getInstance();
  final String? storedLocale = prefs.getString(LocaleController.prefsKey);
  final double? storedFontScale = prefs.getDouble(FontScaleController.prefsKey);

  runApp(
    App(
      prefs: prefs,
      localeController: LocaleController(storedLocale),
      themeController: ThemeController(prefs),
      fontScaleController: FontScaleController(storedFontScale),
      repository: PromptRepository(),
    ),
  );
}
