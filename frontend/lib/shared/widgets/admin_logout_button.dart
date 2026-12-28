import 'package:material_ui/material_ui.dart';
import 'package:orca_frontend/core/localization/language_notifier.dart';

class AdminLogoutButton extends StatelessWidget {
  const AdminLogoutButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tr('Toka', 'Log out'),
      onPressed: onPressed,
      visualDensity: VisualDensity.compact,
      icon: const Icon(Icons.logout_rounded),
    );
  }
}
