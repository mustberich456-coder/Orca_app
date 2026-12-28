/// ORCA Financing - Shared Widget: LanguageMenuButton
///
/// Popup menu to switch between Swahili and English.
library orca_frontend.shared.widgets.language_menu_button;

import 'package:material_ui/material_ui.dart';
import 'package:orca_frontend/core/localization/language_notifier.dart';

/// Language selection popup button.
class LanguageMenuButton extends StatelessWidget {
  const LanguageMenuButton({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: appLanguage,
      builder: (context, language, _) => PopupMenuButton<String>(
        tooltip: tr('Lugha', 'Language'),
        initialValue: language,
        onSelected: updateLanguage,
        itemBuilder: (context) => const [
          PopupMenuItem(value: 'sw', child: Text('Kiswahili')),
          PopupMenuItem(value: 'en', child: Text('English')),
        ],
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Center(
            child: Text(
              language.toUpperCase(),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ),
      ),
    );
  }
}
