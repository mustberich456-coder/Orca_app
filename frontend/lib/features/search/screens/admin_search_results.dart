/// ORCA Financing - Admin Search Results Screen
library orca_frontend.features.search.screens.admin_search_results;

import 'package:material_ui/material_ui.dart';
import 'package:orca_frontend/core/localization/language_notifier.dart';
import 'package:orca_frontend/core/network/api_client.dart';
import 'package:orca_frontend/core/utils/helpers.dart';
import 'package:orca_frontend/shared/services/api_service.dart';
import 'package:orca_frontend/shared/services/session_service.dart';
import 'package:orca_frontend/shared/widgets/orca_card.dart';
import 'package:orca_frontend/shared/widgets/section_title.dart';

/// Admin search results screen showing matching users, devices, transactions.
class AdminSearchResults extends StatefulWidget {
  final String query;
  const AdminSearchResults({super.key, required this.query});

  @override
  State<AdminSearchResults> createState() => _AdminSearchResultsState();
}

class _AdminSearchResultsState extends State<AdminSearchResults> {
  List<Map<String, dynamic>> u = [], d = [], t = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final apiService = ApiService(
        client: ApiClient(token: null, onUnauthorized: () {}),
        session: SessionService(),
      );
      final users = await apiService.getAdminUsers(limit: 500, offset: 0);
      final devices = await apiService.getAdminDevices();
      final payments = await apiService.getAdminPayments();
      u = users.map((e) => e.toMap()).toList();
      d = devices.map((e) => e.toMap()).toList();
      t = payments.map((e) => e.toMap()).toList();
    } catch (e) {
      if (mounted) showMessage(context, readableError(e));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  bool matches(dynamic v) => toMap(v)
      .values
      .join(' ')
      .toLowerCase()
      .contains(widget.query.toLowerCase());

  @override
  Widget build(BuildContext context) {
    final us = u.where(matches).toList(),
        ds = d.where(matches).toList(),
        ts = t.where(matches).toList();
    return Scaffold(
      appBar: AppBar(
        title: Text('${tr('Search', 'Search')}: ${widget.query}'),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(padding: const EdgeInsets.all(18), children: [
              SectionTitle('${tr('Users', 'Users')} (${us.length})'),
              ...us.map((v) => OrcaCard(
                    child: Text(
                      v['full_name']?.toString() ?? tr('User', 'User'),
                    ),
                  )),
              const SizedBox(height: 16),
              SectionTitle('${tr('Devices', 'Devices')} (${ds.length})'),
              ...ds.map((v) => OrcaCard(
                    child: Text(
                      v['device_label']?.toString() ?? tr('Device', 'Device'),
                    ),
                  )),
              const SizedBox(height: 16),
              SectionTitle(
                  '${tr('Transactions', 'Transactions')} (${ts.length})'),
              ...ts.map((v) => OrcaCard(
                    child: Text(
                      '${money(v['amount'])} ${v['reference']?.toString() ?? ''}',
                    ),
                  )),
            ]),
    );
  }
}
