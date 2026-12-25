/// ORCA Financing - Admin Transactions Screen
library orca_frontend.features.payments.screens.admin_transactions;

import 'package:flutter/material.dart';
import 'package:orca_frontend/core/constants/app_constants.dart';
import 'package:orca_frontend/core/localization/language_notifier.dart';
import 'package:orca_frontend/core/network/api_client.dart';
import 'package:orca_frontend/core/utils/helpers.dart';
import 'package:orca_frontend/features/search/screens/admin_search_results.dart';
import 'package:orca_frontend/shared/models/shared_models.dart';
import 'package:orca_frontend/shared/services/api_service.dart';
import 'package:orca_frontend/shared/services/session_service.dart';
import 'package:orca_frontend/shared/widgets/admin_search_bar.dart';
import 'package:orca_frontend/shared/widgets/orca_card.dart';
import 'package:orca_frontend/shared/widgets/section_title.dart';
import 'package:orca_frontend/shared/widgets/status_pill.dart';

/// Admin transactions screen.
class AdminTransactionsPage extends StatefulWidget {
  const AdminTransactionsPage({super.key});

  @override
  State<AdminTransactionsPage> createState() => _AdminTransactionsPageState();
}

class _AdminTransactionsPageState extends State<AdminTransactionsPage> {
  List<Payment> _transactions = [];
  bool loading = true;
  String filter = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final apiService = ApiService(
        client: ApiClient(token: null, onUnauthorized: () {}),
        session: SessionService(),
      );
      _transactions = await apiService.getAdminPayments();
    } catch (e) {
      if (mounted) showMessage(context, readableError(e));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = _transactions.where((t) {
      final combined = '${t.amount ?? ''} ${t.reference ?? ''} '
          '${t.phone ?? ''} ${t.fullName ?? ''} '
          '${t.status ?? ''}'.toLowerCase();
      return combined.contains(filter.toLowerCase());
    }).toList();

    return SafeArea(
        child: RefreshIndicator(
            onRefresh: _load,
            child: ListView(padding: const EdgeInsets.all(18), children: [
              AdminSearchBar(
                  onSearch: (q) => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => AdminSearchResults(query: q)))),
              const SizedBox(height: 18),
              SectionTitle(
                tr('Miamala yote', 'All Transactions'),
                subtitle: tr(
                  'All transactions processed.',
                  'All transactions processed.',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                  onChanged: (v) => setState(() => filter = v),
                  decoration: InputDecoration(
                      hintText: tr('Chuja miamala', 'Filter transactions'),
                      prefixIcon: Icon(Icons.search))),
              const SizedBox(height: 12),
              if (loading)
                const Center(child: CircularProgressIndicator())
              else if (list.isEmpty)
                OrcaCard(
                    child: Text(
                        tr(
                          'Hakuna muamala uliopatikana.',
                          'No transactions found.',
                        ),
                        style: TextStyle(color: orcaMuted)))
              else
                ...list.map((t) {
                  return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: OrcaCard(
                          child: Row(children: [
                        const Icon(Icons.receipt_long, color: orcaRed),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(money(t.amount),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold)),
                              Text(t.reference ?? '-',
                                  style: const TextStyle(
                                      color: orcaMuted, fontSize: 12)),
                              Text(
                                  '${t.phone ?? t.fullName ?? ''} • ${formatDate(t.createdAt)}',
                                  style: const TextStyle(
                                      color: orcaMuted, fontSize: 11))
                            ])),
                        StatusPill(t.status ?? 'pending')
                      ])));
                })
            ])));
  }
}
