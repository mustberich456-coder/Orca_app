/// ORCA Financing - Shared Widget: StatusPill
///
/// A pill-shaped badge that displays a status with localized text.
library orca_frontend.shared.widgets.status_pill;

import 'package:flutter/material.dart';
import 'package:orca_frontend/core/constants/app_constants.dart';
import 'package:orca_frontend/core/localization/language_notifier.dart';

/// Status pill badge.
class StatusPill extends StatelessWidget {
  final String status;

  const StatusPill(this.status, {super.key});

  @override
  Widget build(BuildContext context) {
    final normalized = status.toLowerCase();

    final Color color = normalized == 'paid' ||
            normalized == 'confirmed' ||
            normalized == 'active'
        ? orcaRed
        : normalized == 'pending'
            ? Colors.orangeAccent
            : Colors.redAccent;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Text(
        switch (normalized) {
          'active' => tr('INAENDELEA', 'ACTIVE'),
          'paid' => tr('IMELIPWA', 'PAID'),
          'confirmed' => tr('IMETHIBITISHWA', 'CONFIRMED'),
          'pending' => tr('INASUBIRI', 'PENDING'),
          'failed' => tr('IMESHINDWA', 'FAILED'),
          'rejected' => tr('IMEKATALIWA', 'REJECTED'),
          'admin' => tr('MSIMAMIZI', 'ADMIN'),
          'customer' => tr('MTUMIAJI', 'CUSTOMER'),
          'super_admin' => tr('MSIMAMIZI MKUU', 'SUPER ADMIN'),
          _ => status.toUpperCase(),
        },
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
