/// ORCA Financing - Main App Entry Point
library orca_frontend.app.app;

import 'package:flutter/material.dart';
import 'package:orca_frontend/core/localization/language_notifier.dart';
import 'package:orca_frontend/core/localization/language_scope.dart';
import 'package:orca_frontend/core/theme/app_theme.dart';
import 'package:orca_frontend/core/theme/theme_notifier.dart';
import 'package:orca_frontend/features/auth/screens/login_screen.dart';

/// Root widget of the ORCA mobile application.
class OrcaApp extends StatelessWidget {
  const OrcaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: appThemeMode,
      builder: (context, themeMode, _) => MaterialApp(
        title: 'ORCA Financing',
        debugShowCheckedModeBanner: false,
        themeMode: themeMode,
        builder: (context, child) => AppLanguageScope(
          language: appLanguage,
          child: child ?? const SizedBox.shrink(),
        ),
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        home: const LoginScreen(),
      ),
    );
  }
}
