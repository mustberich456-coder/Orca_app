/// ORCA Financing - Application Theme and Colors
///
/// Centralized color palette and ThemeData builders.
/// All UI colors are defined here to guarantee visual consistency
/// across dark and light modes.
library orca_frontend.core.theme.app_theme;

import 'package:flutter/material.dart';
import 'package:orca_frontend/core/constants/app_constants.dart';

/// Builds a [ThemeData] for the given [brightness].
ThemeData buildTheme(Brightness brightness) {
  final isDark = brightness == Brightness.dark;
  final background = isDark ? orcaBlack : kLightBackground;
  final surface = isDark ? orcaSurface : Colors.white;
  final inputFill = isDark ? orcaCard : kLightInputFill;
  final border = isDark ? kDarkBorder : kLightBorder;

  return ThemeData(
    brightness: brightness,
    scaffoldBackgroundColor: background,
    primaryColor: orcaRed,
    colorScheme: ColorScheme(
      brightness: brightness,
      primary: orcaRed,
      onPrimary: Colors.white,
      secondary: orcaRed,
      onSecondary: Colors.white,
      error: const Color(0xFFFF6464),
      onError: Colors.white,
      surface: surface,
      onSurface: isDark ? orcaText : kLightOnSurface,
    ),
    useMaterial3: true,
    fontFamily: 'Roboto',
    appBarTheme: AppBarTheme(
      backgroundColor: background,
      foregroundColor: isDark ? orcaText : kLightOnSurface,
      elevation: 0,
      centerTitle: false,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: inputFill,
      hintStyle: const TextStyle(color: orcaMuted),
      labelStyle: const TextStyle(color: orcaMuted),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: orcaRed),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: orcaRed,
        foregroundColor: orcaBlack,
        disabledBackgroundColor: orcaRed.withValues(alpha: 0.4),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    ),
  );
}

/// Returns the border color appropriate for the current brightness.
Color orcaBorderColor(Brightness brightness) {
  return brightness == Brightness.dark ? kDarkBorder : kLightBorder;
}
