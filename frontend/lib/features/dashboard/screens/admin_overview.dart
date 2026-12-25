/// ORCA Financing - Admin Overview Screen
library orca_frontend.features.dashboard.screens.admin_overview;

import 'package:flutter/material.dart';
import 'package:orca_frontend/core/constants/app_constants.dart';
import 'package:orca_frontend/core/localization/language_notifier.dart';
import 'package:orca_frontend/core/network/api_client.dart';
import 'package:orca_frontend/core/utils/helpers.dart';
import 'package:orca_frontend/features/dashboard/controllers/dashboard_controller.dart';
import 'package:orca_frontend/shared/services/api_service.dart';
import 'package:orca_frontend/shared/services/session_service.dart';
import 'package:orca_frontend/shared/widgets/admin_overview_charts.dart';
import 'package:orca_frontend/shared/widgets/admin_search_bar.dart';
import 'package:orca_frontend/shared/widgets/orca_card.dart';
import 'package:orca_frontend/shared/widgets/section_title.dart';
import 'package:orca_frontend/shared/widgets/status_pill.dart';

/// Admin dashboard overview screen.
class AdminOverview extends StatefulWidget {
  const AdminOverview({super.key});

  @override
  State<AdminOverview> createState() => _AdminOverviewState();
}

class _AdminOverviewState extends State<AdminOverview> {
  late final DashboardController _controller;
  Map<String, dynamic> summary = {};
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _controller = DashboardController(
      apiService: ApiService(
        client: ApiClient(token: null, onUnauthorized: () {}),
        session: SessionService(),
      ),
    );
    _load();
  }

  Future<void> _load() async {
    await _controller.loadAdminSummary();
    if (!mounted) return;
    setState(() {
      summary = _controller.summary?.toMap() ?? {};
      loading = _controller.isLoading;
    });
  }

  Widget statCard(
    String title,
    dynamic value,
    IconData icon, {
    bool currency = false,
  }) {
    return OrcaCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: orcaRed, size: 23),
          const SizedBox(height: 10),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              currency ? money(value) : (value ?? 0).toString(),
              style: const TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: orcaMuted,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            AdminSearchBar(
                onSearch: (q) => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const AdminSearchResults(query: q)))),
            const SizedBox(height: 18),
            Text(
              tr('Dashibodi', 'Dashboard'),
              style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              tr('Karibu, Msimamizi', 'Welcome, Administrator'),
              style: const TextStyle(color: orcaMuted),
            ),
            const SizedBox(height: 25),
            if (loading)
              const Center(child: CircularProgressIndicator())
            else ...[
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.35,
                children: [
                  statCard(
                    tr('Watumiaji wote', 'Total users'),
                    summary['users'],
                    Icons.people_outline,
                  ),
                  statCard(
                    tr('Vifaa vilivyosajiliwa', 'Registered devices'),
                    summary['devices'],
                    Icons.devices,
                  ),
                  statCard(
                    tr('Jumla ya mikopo', 'Total loans'),
                    summary['loans'],
                    Icons.account_balance_outlined,
                  ),
                  statCard(
                    tr('Deni lililosalia', 'Outstanding'),
                    summary['outstanding'],
                    Icons.money_off,
                    currency: true,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              OrcaCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr('MALIPO YALIYOTHIBITISHWA', 'CONFIRMED PAYMENTS'),
                      style: TextStyle(
                        color: orcaMuted,
                        letterSpacing: 1,
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      money(summary['confirmed_payments']),
                      style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        color: orcaRed,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 18),
            AdminOverviewCharts(
              users: asNum(summary['users']),
              devices: asNum(summary['devices']),
              loans: asNum(summary['loans']),
              payments: asNum(summary['confirmed_payments']),
              outstanding: asNum(summary['outstanding']),
            ),
            const SizedBox(height: 16),
            const SizedBox(height: 25),
            SectionTitle(tr('Taarifa muhimu', 'Quick information')),
            const SizedBox(height: 12),
            OrcaCard(
              child: Text(
                tr(
                  'Tumia Sajili Kompyuta kuweka mteja, kifaa na taarifa za '
                      'mkopo. Takwimu za dashibodi zinatoka kwenye ORCA API.',
                  'Use Register PC to add a customer, device and loan details. '
                      'Dashboard statistics are provided by the ORCA API.',
                ),
                style: TextStyle(color: orcaMuted, height: 1.6),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
