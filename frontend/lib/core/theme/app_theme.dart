/// ORCA Financing - Application Theme
///
/// Dark-first banking-style theme inspired by modern fintech apps.
library orca_frontend.core.theme.app_theme;

import 'package:material_ui/material_ui.dart';
import 'package:orca_frontend/core/constants/app_constants.dart';

ThemeData buildTheme(Brightness brightness) {
  final isDark = brightness == Brightness.dark;
  final bg = isDark ? orcaBlack : kLightBackground;
  final surface = isDark ? orcaSurface : Colors.white;
  final inputFill = isDark ? orcaCard : kLightInputFill;
  final border = isDark ? kDarkBorder : kLightBorder;
  final onSurface = isDark ? orcaText : kLightOnSurface;

  return ThemeData(
    brightness: brightness,
    scaffoldBackgroundColor: bg,
    primaryColor: orcaRed,
    useMaterial3: true,
    fontFamily: 'Roboto',

    colorScheme: ColorScheme(
      brightness: brightness,
      primary: orcaRed,
      onPrimary: Colors.white,
      secondary: orcaGradEnd,
      onSecondary: Colors.white,
      error: const Color(0xFFFF6464),
      onError: Colors.white,
      surface: surface,
      onSurface: onSurface,
    ),

    // ── AppBar ──────────────────────────────────────────────────────────────
    appBarTheme: AppBarTheme(
      backgroundColor: bg,
      foregroundColor: onSurface,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        color: onSurface,
        fontSize: 18,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.3,
      ),
      iconTheme: IconThemeData(color: onSurface),
    ),

    // ── Bottom Navigation ───────────────────────────────────────────────────
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: isDark ? orcaSurface : Colors.white,
      indicatorColor: orcaRed.withValues(alpha: 0.18),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return const IconThemeData(color: orcaRed);
        }
        return IconThemeData(
            color: isDark ? orcaMuted : const Color(0xFF9099AF));
      }),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return const TextStyle(
            color: orcaRed,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          );
        }
        return TextStyle(
          color: isDark ? orcaMuted : const Color(0xFF9099AF),
          fontSize: 11,
        );
      }),
      surfaceTintColor: Colors.transparent,
      shadowColor: Colors.black38,
      elevation: 8,
    ),

    // ── Input Fields ────────────────────────────────────────────────────────
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: inputFill,
      hintStyle: TextStyle(color: orcaMuted, fontSize: 14),
      labelStyle:
          TextStyle(color: isDark ? orcaMuted : const Color(0xFF7B8599)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: border, width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: orcaRed, width: 1.5),
      ),
    ),

    // ── Elevated Button ─────────────────────────────────────────────────────
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: orcaRed,
        foregroundColor: Colors.white,
        disabledBackgroundColor: orcaRed.withValues(alpha: 0.35),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        textStyle: const TextStyle(
          fontWeight: FontWeight.w700,
          fontSize: 15,
          letterSpacing: 0.5,
        ),
      ),
    ),

    // ── Outlined Button ─────────────────────────────────────────────────────
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: orcaRed,
        side: const BorderSide(color: orcaRed),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
    ),

    // ── Divider ──────────────────────────────────────────────────────────────
    dividerTheme: DividerThemeData(
      color: kDividerColor,
      thickness: 0.8,
      space: 1,
    ),

    // ── Card ─────────────────────────────────────────────────────────────────
    cardTheme: CardThemeData(
      color: surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: border),
      ),
    ),
  );
}

/// Returns the border color for the given brightness.
Color orcaBorderColor(Brightness brightness) =>
    brightness == Brightness.dark ? kDarkBorder : kLightBorder;
