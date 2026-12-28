/// ORCA Financing - Admin Overview Screen
library orca_frontend.features.dashboard.screens.admin_overview;

import 'package:material_ui/material_ui.dart';
import 'package:orca_frontend/core/constants/app_constants.dart';
import 'package:orca_frontend/core/localization/language_notifier.dart';
import 'package:orca_frontend/core/localization/language_scope.dart';
import 'package:orca_frontend/core/network/api_client.dart';
import 'package:orca_frontend/core/utils/helpers.dart';
import 'package:orca_frontend/features/dashboard/controllers/dashboard_controller.dart';
import 'package:orca_frontend/features/search/screens/admin_search_results.dart';
import 'package:orca_frontend/shared/services/api_service.dart';
import 'package:orca_frontend/shared/services/session_service.dart';
import 'package:orca_frontend/shared/widgets/admin_overview_charts.dart';
import 'package:orca_frontend/shared/widgets/orca_card.dart';
import 'package:orca_frontend/shared/widgets/orca_logo.dart';
import 'package:orca_frontend/shared/widgets/settings_panel.dart';

class AdminOverview extends StatefulWidget {
  const AdminOverview({super.key, required this.onLogout});

  final VoidCallback onLogout;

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

  @override
  Widget build(BuildContext context) {
    watchAppLanguage(context);
    return Scaffold(
      backgroundColor: orcaBlack,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _load,
          color: orcaRed,
          backgroundColor: orcaCard,
          child: CustomScrollView(
            slivers: [
              // ── Top bar ───────────────────────────────────────────────
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(22, 22, 22, 0),
                  child: Row(
                    children: [
                      // ORCA Logo
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: orcaCard,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: kDarkBorder, width: 0.8),
                        ),
                        padding: const EdgeInsets.all(6),
                        child: const OrcaLogo(size: 28),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tr('Habari, Msimamizi', 'Hi, Admin'),
                              style: TextStyle(
                                color: orcaMuted,
                                fontSize: 12,
                              ),
                            ),
                            Text(
                              tr('Dashibodi', 'Dashboard'),
                              style: TextStyle(
                                color: orcaText,
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                      // More / Settings
                      GestureDetector(
                        onTap: () => showSettingsPanel(context),
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: orcaCard,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: kDarkBorder, width: 0.8),
                          ),
                          child: Icon(Icons.tune_rounded,
                              color: orcaMuted, size: 22),
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Search
                      GestureDetector(
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const AdminSearchResults(query: ''),
                          ),
                        ),
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: orcaCard,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: kDarkBorder, width: 0.8),
                          ),
                          child: Icon(Icons.search_rounded,
                              color: orcaMuted, size: 22),
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: widget.onLogout,
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: orcaCard,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: kDarkBorder, width: 0.8),
                          ),
                          child: Icon(Icons.logout_rounded,
                              color: orcaMuted, size: 22),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SliverToBoxAdapter(child: SizedBox(height: 24)),

              if (loading)
                const SliverFillRemaining(
                  child: Center(
                    child: CircularProgressIndicator(color: orcaRed),
                  ),
                )
              else ...[
                // ── Hero confirmed-payments card ──────────────────────
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 22),
                    child: OrcaGradientCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.verified_rounded,
                                  color: Colors.white70, size: 16),
                              const SizedBox(width: 6),
                              Text(
                                tr('MALIPO YALIYOTHIBITISHWA',
                                    'CONFIRMED PAYMENTS'),
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 11,
                                  letterSpacing: 1.2,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const Spacer(),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: const Text(
                                  'LIVE',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Text(
                            money(summary['confirmed_payments']),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 34,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.5,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            tr('Jumla ya malipo yaliyoingia',
                                'Total collected payments'),
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                const SliverToBoxAdapter(child: SizedBox(height: 24)),

                // ── 4-stat grid ───────────────────────────────────────
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 22),
                  sliver: SliverGrid.count(
                    crossAxisCount: 2,
                    mainAxisSpacing: 14,
                    crossAxisSpacing: 14,
                    childAspectRatio: 1.45,
                    children: [
                      _StatCard(
                        icon: Icons.people_alt_rounded,
                        label: tr('Watumiaji', 'Users'),
                        value: (summary['users'] ?? 0).toString(),
                        iconColor: const Color(0xFF7B8FFF),
                        iconBg: const Color(0xFF7B8FFF),
                      ),
                      _StatCard(
                        icon: Icons.computer_rounded,
                        label: tr('Vifaa', 'Devices'),
                        value: (summary['devices'] ?? 0).toString(),
                        iconColor: const Color(0xFF4ECDC4),
                        iconBg: const Color(0xFF4ECDC4),
                      ),
                      _StatCard(
                        icon: Icons.account_balance_rounded,
                        label: tr('Mikopo', 'Loans'),
                        value: (summary['loans'] ?? 0).toString(),
                        iconColor: const Color(0xFFFFB84C),
                        iconBg: const Color(0xFFFFB84C),
                      ),
                      _StatCard(
                        icon: Icons.money_off_csred_rounded,
                        label: tr('Deni', 'Outstanding'),
                        value: money(summary['outstanding']),
                        iconColor: orcaRed,
                        iconBg: orcaRed,
                        smallValue: true,
                      ),
                    ],
                  ),
                ),

                const SliverToBoxAdapter(child: SizedBox(height: 24)),

                // ── Charts section ────────────────────────────────────
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 22),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tr('Muhtasari', 'Overview'),
                          style: TextStyle(
                            color: orcaText,
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 14),
                        OrcaCard(
                          color: orcaCard,
                          child: AdminOverviewCharts(
                            users: asNum(summary['users']),
                            devices: asNum(summary['devices']),
                            loans: asNum(summary['loans']),
                            payments: asNum(summary['confirmed_payments']),
                            outstanding: asNum(summary['outstanding']),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SliverToBoxAdapter(child: SizedBox(height: 24)),

                // ── Info card ─────────────────────────────────────────
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 22),
                    child: OrcaCard(
                      color: orcaCard,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: orcaRed.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(Icons.info_outline_rounded,
                                color: orcaRed, size: 20),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Text(
                              tr(
                                'Tumia Sajili Kompyuta kuweka mteja, kifaa na '
                                    'taarifa za mkopo.',
                                'Use Register PC to add a customer, device and '
                                    'loan details.',
                              ),
                              style: TextStyle(
                                color: orcaMutedLight,
                                height: 1.6,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                const SliverToBoxAdapter(child: SizedBox(height: 32)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Stat Card Widget ─────────────────────────────────────────────────────────

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color iconColor;
  final Color iconBg;
  final bool smallValue;

  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.iconColor,
    required this.iconBg,
    this.smallValue = false,
  });

  @override
  Widget build(BuildContext context) {
    return OrcaStatCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: iconBg.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  value,
                  style: TextStyle(
                    color: orcaText,
                    fontSize: smallValue ? 16 : 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: TextStyle(
                  color: orcaMuted,
                  fontSize: 11,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
