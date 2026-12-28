/// ORCA Financing - Shared Widget: CustomerTopBar
///
/// Top bar for customer screens with language and theme buttons.
library orca_frontend.shared.widgets.customer_top_bar;

import 'package:material_ui/material_ui.dart';
import 'package:orca_frontend/shared/widgets/language_menu_button.dart';
import 'package:orca_frontend/shared/widgets/theme_mode_button.dart';

/// Customer top bar.
class CustomerTopBar extends StatelessWidget {
  const CustomerTopBar({super.key});

  @override
  Widget build(BuildContext context) {
    return const SafeArea(
      bottom: false,
      child: Align(
        alignment: Alignment.centerRight,
        child: Padding(
          padding: EdgeInsets.fromLTRB(8, 4, 12, 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              LanguageMenuButton(),
              ThemeModeButton(),
            ],
          ),
        ),
      ),
    );
  }
}
