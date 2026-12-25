/// ORCA Financing - Shared Preferences Storage Service
///
/// Thin wrapper around [SharedPreferences] for session and settings
/// persistence. Centralizes all key names in one place.
library orca_frontend.core.storage.shared_prefs;

import 'package:shared_preferences/shared_preferences.dart';

/// Keys used for persisting session and settings.
class StorageKeys {
  static const String token = 'orca_token';
  static const String user = 'orca_user';
  static const String darkMode = 'orca_dark_mode';
  static const String language = 'orca_language';
}

/// Simple key-value storage backed by [SharedPreferences].
class StorageService {
  StorageService._internal();

  static final StorageService instance = StorageService._internal();

  SharedPreferences? _prefs;

  /// Initializes the service. Must be called before any read/write.
  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  SharedPreferences get prefs {
    if (_prefs == null) {
      throw StateError('StorageService not initialized. Call init() first.');
    }
    return _prefs!;
  }

  // ---- Token ----

  String? getToken() => prefs.getString(StorageKeys.token);

  Future<void> setToken(String value) async {
    await prefs.setString(StorageKeys.token, value);
  }

  Future<void> removeToken() async {
    await prefs.remove(StorageKeys.token);
  }

  // ---- User ----

  String? getUserJson() => prefs.getString(StorageKeys.user);

  Future<void> setUserJson(String value) async {
    await prefs.setString(StorageKeys.user, value);
  }

  Future<void> removeUser() async {
    await prefs.remove(StorageKeys.user);
  }

  // ---- Theme ----

  bool? getDarkMode() => prefs.getBool(StorageKeys.darkMode);

  Future<void> setDarkMode(bool value) async {
    await prefs.setBool(StorageKeys.darkMode, value);
  }

  // ---- Language ----

  String? getLanguage() => prefs.getString(StorageKeys.language);

  Future<void> setLanguage(String value) async {
    await prefs.setString(StorageKeys.language, value);
  }

  // ---- Session clear ----

  Future<void> clearSession() async {
    await removeToken();
    await removeUser();
  }
}
