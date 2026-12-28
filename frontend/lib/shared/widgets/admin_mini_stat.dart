/// ORCA Financing - Shared Widget: AdminMiniStat
///
/// Small stat card used on admin screens.
library orca_frontend.shared.widgets.admin_mini_stat;

import 'package:material_ui/material_ui.dart';
import 'package:orca_frontend/core/constants/app_constants.dart';
import 'package:orca_frontend/shared/widgets/orca_card.dart';

/// Mini stat card.
class AdminMiniStat extends StatelessWidget {
  final String title;
  final dynamic value;
  final IconData icon;

  const AdminMiniStat({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) => OrcaCard(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: orcaRed),
            const SizedBox(height: 8),
            Text(
              value.toString(),
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 20,
              ),
            ),
            Text(
              title,
              style: const TextStyle(fontSize: 12),
            ),
          ],
        ),
      );
}
