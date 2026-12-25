/// ORCA Financing - Shared Widget: ThemeModeButton
///
/// Toggles between light and dark theme.
library orca_frontend.shared.widgets.theme_mode_button;

import 'package:flutter/material.dart';
import 'package:orca_frontend/core/constants/app_constants.dart';
import 'package:orca_frontend/core/localization/language_notifier.dart';
import 'package:orca_frontend/core/theme/theme_notifier.dart';

/// Theme mode toggle button.
class ThemeModeButton extends StatelessWidget {
  const ThemeModeButton({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: appThemeMode,
      builder: (context, mode, _) => IconButton(
        tooltip: mode == ThemeMode.dark
            ? tr('Badilisha kwenda mwanga', 'Switch to light')
            : tr('Badilisha kwenda giza', 'Switch to dark'),
        onPressed: () => updateThemeMode(
          mode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark,
        ),
        visualDensity: VisualDensity.compact,
        icon: Icon(
          mode == ThemeMode.dark ? Icons.light_mode_outlined : Icons.dark_mode,
        ),
      ),
    );
  }
}
