/// ORCA Financing - Shared Widget: OrcaLogo
///
/// Displays the ORCA logo with a fallback icon if the asset is missing.
library orca_frontend.shared.widgets.orca_logo;

import 'package:material_ui/material_ui.dart';
import 'package:orca_frontend/core/config/app_config.dart';
import 'package:orca_frontend/core/constants/app_constants.dart';

/// ORCA logo widget.
class OrcaLogo extends StatelessWidget {
  final double size;

  const OrcaLogo({super.key, this.size = 48});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Image.asset(
        AppAssets.orcaLogo,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) {
          return Icon(
            Icons.image_not_supported_outlined,
            color: orcaRed,
            size: size * 0.9,
          );
        },
      ),
    );
  }
}
