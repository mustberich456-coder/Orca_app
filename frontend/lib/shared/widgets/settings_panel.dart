/// ORCA Financing - Settings Panel
///
/// A bottom-sheet panel with theme and language toggles.
/// Shown from both admin and customer navigation bars.
library orca_frontend.shared.widgets.settings_panel;

import 'package:material_ui/material_ui.dart';
import 'package:orca_frontend/core/constants/app_constants.dart';
import 'package:orca_frontend/core/localization/language_notifier.dart';
import 'package:orca_frontend/core/localization/language_scope.dart';
import 'package:orca_frontend/core/theme/theme_notifier.dart';

/// Shows the settings bottom sheet.
void showSettingsPanel(BuildContext context) {
  showModalBottomSheet(
    context: context,
    backgroundColor: orcaCard,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (_) => const _SettingsPanelContent(),
  );
}

class _SettingsPanelContent extends StatelessWidget {
  const _SettingsPanelContent();

  @override
  Widget build(BuildContext context) {
    watchAppLanguage(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Handle bar
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: kDarkBorder,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 20),

            Text(
              tr('Mipangilio', 'Settings'),
              style: TextStyle(
                color: orcaText,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 20),

            // ── Theme toggle ──────────────────────────────────────────
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: orcaCardAlt,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: kDarkBorder, width: 0.8),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: orcaRed.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.brightness_6_rounded,
                        color: orcaRed, size: 20),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tr('Muonekano', 'Appearance'),
                          style: TextStyle(
                            color: orcaText,
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                        ValueListenableBuilder<ThemeMode>(
                          valueListenable: appThemeMode,
                          builder: (context, mode, _) => Text(
                            mode == ThemeMode.dark
                                ? tr('Giza (sasa hivi)', 'Dark (current)')
                                : tr('Mwanga (sasa hivi)', 'Light (current)'),
                            style: TextStyle(color: orcaMuted, fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  ),
                  ValueListenableBuilder<ThemeMode>(
                    valueListenable: appThemeMode,
                    builder: (context, mode, _) => GestureDetector(
                      onTap: () => updateThemeMode(
                        mode == ThemeMode.dark
                            ? ThemeMode.light
                            : ThemeMode.dark,
                      ),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: 52,
                        height: 28,
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          color: mode == ThemeMode.dark
                              ? orcaRed
                              : orcaMuted.withValues(alpha: 0.3),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: AnimatedAlign(
                          duration: const Duration(milliseconds: 200),
                          alignment: mode == ThemeMode.dark
                              ? Alignment.centerRight
                              : Alignment.centerLeft,
                          child: Container(
                            width: 22,
                            height: 22,
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              mode == ThemeMode.dark
                                  ? Icons.dark_mode_rounded
                                  : Icons.light_mode_rounded,
                              size: 13,
                              color: mode == ThemeMode.dark
                                  ? orcaRed
                                  : const Color(0xFFFFB84C),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // ── Language selector ─────────────────────────────────────
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: orcaCardAlt,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: kDarkBorder, width: 0.8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: orcaTeal.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.language_rounded,
                            color: orcaTeal, size: 20),
                      ),
                      const SizedBox(width: 14),
                      Text(
                        tr('Lugha', 'Language'),
                        style: TextStyle(
                          color: orcaText,
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  ValueListenableBuilder<String>(
                    valueListenable: appLanguage,
                    builder: (context, lang, _) => Row(
                      children: [
                        _LangChip(
                          label: 'Kiswahili',
                          code: 'sw',
                          selected: lang == 'sw',
                        ),
                        const SizedBox(width: 10),
                        _LangChip(
                          label: 'English',
                          code: 'en',
                          selected: lang == 'en',
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

class _LangChip extends StatelessWidget {
  final String label;
  final String code;
  final bool selected;

  const _LangChip({
    required this.label,
    required this.code,
    required this.selected,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => updateLanguage(code),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? orcaTeal : orcaCard,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? orcaTeal : kDarkBorder,
            width: 0.8,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : orcaMuted,
            fontSize: 13,
            fontWeight: selected ? FontWeight.w700 : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}
