/// ORCA Financing - Centralized Application Configuration
///
/// All API and environment configuration lives here.
/// The API base URL is read from the `API_URL` environment variable
/// (passed via `--dart-define=API_URL=...` at build time).
/// No unregistered domain is hardcoded. A safe localhost fallback
/// is used only when the variable is not provided.
library orca_frontend.core.config;

/// Base URL for the ORCA API.
///
/// Configure at build time:
///   flutter build --dart-define=API_URL=https://api.yourdomain.com/api
///
/// Falls back to the Android emulator's host bridge for local development.
const String apiBase = String.fromEnvironment(
  'API_URL',
  defaultValue: 'http://127.0.0.1:3100/api',
);

/// Whether the app is running in production (non-localhost API).
bool get isProduction =>
    !apiBase.contains('localhost') && !apiBase.contains('127.0.0.1');

/// API request timeout in seconds.
const int apiTimeoutSeconds = 30;

/// Shared preference keys used across the app.
class PrefKeys {
  static const String token = 'orca_token';
  static const String user = 'orca_user';
  static const String darkMode = 'orca_dark_mode';
  static const String language = 'orca_language';
}

/// Supported languages.
class AppLanguages {
  static const String swahili = 'sw';
  static const String english = 'en';

  static const List<String> all = [swahili, english];

  static String name(String code) {
    switch (code) {
      case swahili:
        return 'Kiswahili';
      case english:
        return 'English';
      default:
        return code;
    }
  }
}

/// Platform-specific asset helpers.
class AppAssets {
  static const String orcaLogo = 'assets/images/orca-logo-w.png';
}

/// Feature flags (can be wired to remote config later).
class AppFeatures {
  static const bool enableAdminRegisterPC = true;
  static const bool enableIdentityReveal = true;
  static const bool enableThemeToggle = true;
  static const bool enableLanguageToggle = true;
}
