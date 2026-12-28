/// ORCA Financing - Shared Widget: StatusPill
library orca_frontend.shared.widgets.status_pill;

import 'package:material_ui/material_ui.dart';
import 'package:orca_frontend/core/constants/app_constants.dart';
import 'package:orca_frontend/core/localization/language_notifier.dart';

/// Pill-shaped status badge.
class StatusPill extends StatelessWidget {
  final String status;

  const StatusPill(this.status, {super.key});

  @override
  Widget build(BuildContext context) {
    final n = status.toLowerCase();

    final Color color;
    final IconData? icon;

    if (n == 'completed' || n == 'paid' || n == 'confirmed' || n == 'active') {
      color = const Color(0xFF4ECDC4);
      icon = Icons.check_circle_outline_rounded;
    } else if (n == 'pending') {
      color = const Color(0xFFFFB84C);
      icon = Icons.schedule_rounded;
    } else if (n == 'admin' || n == 'super_admin') {
      color = orcaRed;
      icon = Icons.shield_outlined;
    } else if (n == 'customer' || n == 'user') {
      color = const Color(0xFF7B8FFF);
      icon = Icons.person_outline_rounded;
    } else {
      color = orcaMuted;
      icon = null;
    }

    final label = switch (n) {
      'active' => tr('INAENDELEA', 'ACTIVE'),
      'paid' => tr('IMELIPWA', 'PAID'),
      'confirmed' => tr('IMETHIBITISHWA', 'CONFIRMED'),
      'completed' => tr('IMEKAMILIKA', 'COMPLETED'),
      'pending' => tr('INASUBIRI', 'PENDING'),
      'failed' => tr('IMESHINDWA', 'FAILED'),
      'rejected' => tr('IMEKATALIWA', 'REJECTED'),
      'admin' => tr('MSIMAMIZI', 'ADMIN'),
      'customer' => tr('MTUMIAJI', 'USER'),
      'super_admin' => tr('SUPER ADMIN', 'SUPER ADMIN'),
      _ => status.toUpperCase(),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.3), width: 0.8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, color: color, size: 11),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }
}
