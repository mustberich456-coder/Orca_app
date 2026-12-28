import 'package:material_ui/material_ui.dart';
import 'package:orca_frontend/app.dart';
import 'package:orca_frontend/core/localization/language_notifier.dart';
import 'package:orca_frontend/core/storage/shared_prefs.dart';
import 'package:orca_frontend/core/theme/theme_notifier.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize persistent storage before the first frame.
  await StorageService.instance.init();

  // Load persisted theme and language.
  appThemeMode.value = await loadThemeMode();
  appLanguage.value = await loadLanguage();

  runApp(const OrcaApp());
}
