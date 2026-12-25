/// ORCA Financing - Shared Widget: OrcaCard
///
/// A styled card container with consistent padding, border, and radius.
library orca_frontend.shared.widgets.orca_card;

import 'package:flutter/material.dart';
import 'package:orca_frontend/core/theme/app_theme.dart';

/// ORCA-styled card.
class OrcaCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;

  const OrcaCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
  });

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: orcaBorderColor(brightness),
        ),
      ),
      child: child,
    );
  }
}
