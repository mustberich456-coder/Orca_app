/// ORCA Financing - Shared Widget: OrcaCard
library orca_frontend.shared.widgets.orca_card;

import 'package:material_ui/material_ui.dart';
import 'package:orca_frontend/core/constants/app_constants.dart';
import 'package:orca_frontend/core/theme/app_theme.dart';

/// Standard dark-surface card with rounded corners and subtle border.
class OrcaCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final Color? color;

  const OrcaCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final bg =
        color ?? (brightness == Brightness.dark ? orcaCard : Colors.white);
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: orcaBorderColor(brightness),
          width: 0.8,
        ),
      ),
      child: child,
    );
  }
}

/// A card with a vivid gradient background (used for the balance hero card).
class OrcaGradientCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final List<Color> colors;
  final AlignmentGeometry begin;
  final AlignmentGeometry end;
  final double borderRadius;

  const OrcaGradientCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(22),
    this.colors = const [orcaGradStart, orcaGradEnd],
    this.begin = Alignment.topLeft,
    this.end = Alignment.bottomRight,
    this.borderRadius = 24,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: colors,
          begin: begin,
          end: end,
        ),
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: [
          BoxShadow(
            color: orcaGradStart.withValues(alpha: 0.35),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: child,
    );
  }
}

/// A dark card with a subtle accent glow (used for stat cards).
class OrcaStatCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;

  const OrcaStatCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final isDark = brightness == Brightness.dark;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: isDark ? orcaCard : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? kDarkBorder : kLightBorder,
          width: 0.8,
        ),
        boxShadow: isDark
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.3),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ]
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: child,
    );
  }
}
