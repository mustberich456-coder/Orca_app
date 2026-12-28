/// ORCA Financing - Theme Mode Notifier
///
/// Manages the application theme mode (light/dark) persisted via
/// [shared_preferences]. Exposes a [ValueNotifier] so the UI can
/// reactively rebuild when the theme changes.
library orca_frontend.core.theme.theme_notifier;

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Key under which the theme preference is stored.
const String _themePrefKey = 'orca_dark_mode';

/// Notifier holding the current [ThemeMode].
final ValueNotifier<ThemeMode> appThemeMode = ValueNotifier(ThemeMode.dark);

/// Persists the given [mode] and updates [appThemeMode].
Future<void> updateThemeMode(ThemeMode mode) async {
  final preferences = await SharedPreferences.getInstance();
  await preferences.setBool(_themePrefKey, mode == ThemeMode.dark);
  appThemeMode.value = mode;
}

/// Loads the persisted theme mode (defaults to dark).
Future<ThemeMode> loadThemeMode() async {
  final preferences = await SharedPreferences.getInstance();
  final isDark = preferences.getBool(_themePrefKey) ?? true;
  return isDark ? ThemeMode.dark : ThemeMode.light;
}
