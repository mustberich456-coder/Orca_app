/// ORCA Financing - Shared Widget: ProfileAvatar
///
/// Circular avatar with network image support and initials fallback.
library orca_frontend.shared.widgets.profile_avatar;

import 'package:material_ui/material_ui.dart';
import 'package:orca_frontend/core/constants/app_constants.dart';

/// Profile avatar with fallback initials.
class ProfileAvatar extends StatelessWidget {
  final String url;
  final String initial;

  const ProfileAvatar({super.key, required this.url, required this.initial});

  @override
  Widget build(BuildContext context) {
    final uri = Uri.tryParse(url);
    final validUrl = uri != null &&
        ['http', 'https'].contains(uri.scheme) &&
        uri.host.isNotEmpty;

    Widget fallback() => Center(
          child: Text(
            initial,
            style: TextStyle(
              color: orcaBlack,
              fontSize: 32,
              fontWeight: FontWeight.bold,
            ),
          ),
        );

    return CircleAvatar(
      radius: 43,
      backgroundColor: orcaRed,
      child: ClipOval(
        child: SizedBox(
          width: 86,
          height: 86,
          child: !validUrl
              ? fallback()
              : Image.network(
                  url,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => fallback(),
                ),
        ),
      ),
    );
  }
}
