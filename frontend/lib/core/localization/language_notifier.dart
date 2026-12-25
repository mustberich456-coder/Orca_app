/// ORCA Financing - Language Notifier
///
/// Manages the application language (Swahili / English) persisted via
/// [shared_preferences]. Exposes a [ValueNotifier] and the [tr] helper
/// used throughout the UI for bilingual strings.
library orca_frontend.core.localization.language_notifier;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Notifier holding the current language code ('sw' or 'en').
final ValueNotifier<String> appLanguage = ValueNotifier('sw');

/// Key under which the language preference is stored.
const String _languagePrefKey = 'orca_language';

/// Returns the Swahili string if the active language is Swahili,
/// otherwise the English string.
String tr(String swahili, String english) =>
    appLanguage.value == 'sw' ? swahili : english;

/// Persists the given [language] and updates [appLanguage].
Future<void> updateLanguage(String language) async {
  final preferences = await SharedPreferences.getInstance();
  await preferences.setString(_languagePrefKey, language);
  appLanguage.value = language;
}

/// Loads the persisted language (defaults to 'sw').
Future<String> loadLanguage() async {
  final preferences = await SharedPreferences.getInstance();
  return preferences.getString(_languagePrefKey) ?? 'sw';
}
