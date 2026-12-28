/// ORCA Financing - Shared Widget: SectionTitle
///
/// A section heading with optional subtitle.
library orca_frontend.shared.widgets.section_title;

import 'package:material_ui/material_ui.dart';

/// Section title with optional subtitle.
class SectionTitle extends StatelessWidget {
  final String title;
  final String? subtitle;

  const SectionTitle(this.title, {super.key, this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.bold,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 5),
          Text(
            subtitle!,
            style: const TextStyle(fontSize: 13),
          ),
        ],
      ],
    );
  }
}
