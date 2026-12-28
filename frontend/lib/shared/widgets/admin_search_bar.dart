/// ORCA Financing - Shared Widget: AdminSearchBar
///
/// Search bar used on admin screens to trigger a search results page.
library orca_frontend.shared.widgets.admin_search_bar;

import 'package:material_ui/material_ui.dart';
import 'package:orca_frontend/core/localization/language_notifier.dart';

/// Admin search bar.
class AdminSearchBar extends StatefulWidget {
  final ValueChanged<String> onSearch;

  const AdminSearchBar({super.key, required this.onSearch});

  @override
  State<AdminSearchBar> createState() => _AdminSearchBarState();
}

class _AdminSearchBarState extends State<AdminSearchBar> {
  final c = TextEditingController();

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: c,
      textInputAction: TextInputAction.search,
      onSubmitted: (v) {
        if (v.trim().isNotEmpty) widget.onSearch(v.trim());
      },
      decoration: InputDecoration(
        hintText: tr('Tafuta ORCA...', 'Search ORCA...'),
        prefixIcon: const Icon(Icons.search),
        suffixIcon: IconButton(
          tooltip: tr('Tafuta', 'Search'),
          icon: const Icon(Icons.arrow_forward),
          onPressed: () => widget.onSearch(c.text.trim()),
        ),
      ),
    );
  }
}
