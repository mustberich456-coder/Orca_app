/// ORCA Financing - Shared Widget: AdminTopBar
///
/// Top bar for admin screens with logo, title, and action buttons.
library orca_frontend.shared.widgets.admin_top_bar;

import 'package:material_ui/material_ui.dart';
import 'package:orca_frontend/core/constants/app_constants.dart';
import 'package:orca_frontend/core/localization/language_notifier.dart';
import 'package:orca_frontend/shared/widgets/orca_logo.dart';
import 'package:orca_frontend/shared/widgets/language_menu_button.dart';
import 'package:orca_frontend/shared/widgets/theme_mode_button.dart';

/// Admin top bar with navigation shortcuts.
class AdminTopBar extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onNavigate;

  const AdminTopBar({
    super.key,
    required this.selectedIndex,
    required this.onNavigate,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
        child: Row(
          children: [
            const OrcaLogo(size: 38),
            const SizedBox(width: 8),
            const Expanded(
              child: Text(
                'ORCA ADMIN',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.8,
                ),
              ),
            ),
            ValueListenableBuilder<String>(
              valueListenable: appLanguage,
              builder: (context, language, _) => Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: language == 'sw' ? 'Wasifu' : 'Profile',
                    onPressed: () => onNavigate(5),
                    color: selectedIndex == 5 ? orcaRed : null,
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.person_outline),
                  ),
                  IconButton(
                    tooltip: language == 'sw' ? 'Sajili' : 'Register',
                    onPressed: () => onNavigate(4),
                    color: selectedIndex == 4 ? orcaRed : null,
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.add_box_outlined),
                  ),
                  const LanguageMenuButton(),
                  const ThemeModeButton(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
