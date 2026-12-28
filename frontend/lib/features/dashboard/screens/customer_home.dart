/// ORCA Financing - Customer Home Screen
library orca_frontend.features.dashboard.screens.customer_home;

import 'package:material_ui/material_ui.dart';
import 'package:orca_frontend/core/constants/app_constants.dart';
import 'package:orca_frontend/core/localization/language_notifier.dart';
import 'package:orca_frontend/core/localization/language_scope.dart';
import 'package:orca_frontend/core/network/api_client.dart';
import 'package:orca_frontend/core/utils/helpers.dart';
import 'package:orca_frontend/features/auth/screens/login_screen.dart';
import 'package:orca_frontend/features/dashboard/controllers/dashboard_controller.dart';
import 'package:orca_frontend/features/payments/screens/history_screen.dart';
import 'package:orca_frontend/features/payments/screens/payment_screen.dart';
import 'package:orca_frontend/features/settings/screens/profile_screen.dart';
import 'package:orca_frontend/shared/services/api_service.dart';
import 'package:orca_frontend/shared/services/session_service.dart';
import 'package:orca_frontend/shared/widgets/orca_card.dart';
import 'package:orca_frontend/shared/widgets/orca_logo.dart';
import 'package:orca_frontend/shared/widgets/settings_panel.dart';
import 'package:orca_frontend/shared/widgets/status_pill.dart';

/// Customer home with bottom nav (Home, Pay, History, Profile).
class CustomerHome extends StatefulWidget {
  const CustomerHome({super.key});

  @override
  State<CustomerHome> createState() => _CustomerHomeState();
}

class _CustomerHomeState extends State<CustomerHome> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    watchAppLanguage(context);
    final pages = [
      const _CustomerDashTab(),
      const PaymentScreen(),
      const HistoryScreen(),
      const ProfileScreen(),
    ];

    return Scaffold(
      backgroundColor: orcaBlack,
      body: IndexedStack(index: _tab, children: pages),
      bottomNavigationBar: _CustomerNavBar(
        selectedIndex: _tab,
        onTap: (i) => setState(() => _tab = i),
      ),
    );
  }
}

// ─── Custom bottom nav ────────────────────────────────────────────────────────

class _CustomerNavBar extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onTap;

  const _CustomerNavBar({required this.selectedIndex, required this.onTap});

  @override
  Widget build(BuildContext context) {
    watchAppLanguage(context);
    final items = [
      _NavItem(icon: Icons.home_rounded, label: tr('Nyumbani', 'Home')),
      _NavItem(icon: Icons.payments_rounded, label: tr('Lipa', 'Pay')),
      _NavItem(icon: Icons.history_rounded, label: tr('Historia', 'History')),
      _NavItem(
          icon: Icons.person_outline_rounded, label: tr('Wasifu', 'Profile')),
    ];

    return Container(
      decoration: BoxDecoration(
        color: orcaSurface,
        border: Border(top: BorderSide(color: kDarkBorder, width: 0.8)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Row(
            children: List.generate(items.length, (i) {
              final item = items[i];
              final selected = i == selectedIndex;
              final isCenter = i == 1; // Pay button gets special treatment

              return Expanded(
                child: GestureDetector(
                  onTap: () => onTap(i),
                  behavior: HitTestBehavior.opaque,
                  child: isCenter
                      ? Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [orcaGradStart, orcaGradEnd],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: [
                                  BoxShadow(
                                    color: orcaRed.withValues(alpha: 0.4),
                                    blurRadius: 12,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: const Icon(Icons.payments_rounded,
                                  color: Colors.white, size: 22),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              item.label,
                              style: const TextStyle(
                                color: orcaRed,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        )
                      : AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            color: selected
                                ? orcaRed.withValues(alpha: 0.12)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(item.icon,
                                  color: selected ? orcaRed : orcaMuted,
                                  size: 22),
                              const SizedBox(height: 4),
                              Text(
                                item.label,
                                style: TextStyle(
                                  color: selected ? orcaRed : orcaMuted,
                                  fontSize: 10,
                                  fontWeight: selected
                                      ? FontWeight.w700
                                      : FontWeight.normal,
                                ),
                              ),
                            ],
                          ),
                        ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

class _NavItem {
  final IconData icon;
  final String label;
  const _NavItem({required this.icon, required this.label});
}

// ─── Dashboard Tab ────────────────────────────────────────────────────────────

class _CustomerDashTab extends StatefulWidget {
  const _CustomerDashTab();

  @override
  State<_CustomerDashTab> createState() => _CustomerDashTabState();
}

class _CustomerDashTabState extends State<_CustomerDashTab> {
  late final DashboardController _controller;

  @override
  void initState() {
    super.initState();
    _controller = DashboardController(
      apiService: ApiService(
        client: ApiClient(token: null, onUnauthorized: () {}),
        session: SessionService(),
      ),
    );
    _controller.loadCustomerData();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _logout() async {
    await SessionService().logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: orcaBlack,
      body: SafeArea(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) => RefreshIndicator(
            onRefresh: _controller.loadCustomerData,
            color: orcaRed,
            backgroundColor: orcaCard,
            child: CustomScrollView(
              slivers: [
                // ── Top Bar ─────────────────────────────────────────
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
                                tr('Karibu', 'Welcome back'),
                                style:
                                    TextStyle(color: orcaMuted, fontSize: 11),
                              ),
                              Text(
                                'ORCA FINANCING',
                                style: TextStyle(
                                  color: orcaText,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1,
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
                              border:
                                  Border.all(color: kDarkBorder, width: 0.8),
                            ),
                            child: Icon(Icons.tune_rounded,
                                color: orcaMuted, size: 20),
                          ),
                        ),
                        const SizedBox(width: 8),
                        // Logout
                        GestureDetector(
                          onTap: _logout,
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: orcaCard,
                              borderRadius: BorderRadius.circular(14),
                              border:
                                  Border.all(color: kDarkBorder, width: 0.8),
                            ),
                            child: Icon(Icons.logout_rounded,
                                color: orcaMuted, size: 20),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SliverToBoxAdapter(child: SizedBox(height: 24)),

                // ── Balance Hero Card ───────────────────────────────
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 22),
                    child: OrcaGradientCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                tr('DENI LILILOSALIA', 'TOTAL OUTSTANDING'),
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 11,
                                  letterSpacing: 1.1,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const Spacer(),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.credit_card_rounded,
                                        color: Colors.white, size: 13),
                                    const SizedBox(width: 4),
                                    Text(
                                      tr('Mkopo', 'Loan'),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Text(
                            money(_controller.totalBalance),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 34,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.5,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              const Icon(Icons.folder_open_rounded,
                                  color: Colors.white60, size: 15),
                              const SizedBox(width: 6),
                              Text(
                                tr(
                                  'Mikopo ${_controller.loans.length}',
                                  '${_controller.loans.length} loan(s)',
                                ),
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                const SliverToBoxAdapter(child: SizedBox(height: 28)),

                // ── My Devices ──────────────────────────────────────
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 22),
                    child: Row(
                      children: [
                        Text(
                          tr('Vifaa vyangu', 'My Devices'),
                          style: TextStyle(
                            color: orcaText,
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          tr('Angalia vyote', 'See all'),
                          style: const TextStyle(
                            color: orcaRed,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 14)),

                if (_controller.isLoading)
                  const SliverToBoxAdapter(
                    child: Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: CircularProgressIndicator(color: orcaRed),
                      ),
                    ),
                  )
                else if (_controller.devices.isEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 22),
                      child: OrcaCard(
                        color: orcaCard,
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: orcaMuted.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(Icons.computer_outlined,
                                  color: orcaMuted, size: 22),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Text(
                                tr(
                                  'Hakuna kompyuta iliyosajiliwa bado.',
                                  'No PC registered to your account yet.',
                                ),
                                style:
                                    TextStyle(color: orcaMuted, fontSize: 13),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 22),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, i) {
                          final device = _controller.devices[i];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _DeviceCard(device: device),
                          );
                        },
                        childCount: _controller.devices.length,
                      ),
                    ),
                  ),

                const SliverToBoxAdapter(child: SizedBox(height: 28)),

                // ── My Loans ────────────────────────────────────────
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 22),
                    child: Text(
                      tr('Mikopo yangu', 'My Loans'),
                      style: TextStyle(
                        color: orcaText,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 14)),

                if (!_controller.isLoading && _controller.loans.isEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 22),
                      child: OrcaCard(
                        color: orcaCard,
                        child: Text(
                          tr('Hakuna mkopo kwa sasa.',
                              'No loans registered yet.'),
                          style: TextStyle(color: orcaMuted, fontSize: 13),
                        ),
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 22),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, i) {
                          final loan = _controller.loans[i];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _LoanCard(loan: loan),
                          );
                        },
                        childCount: _controller.loans.length,
                      ),
                    ),
                  ),

                const SliverToBoxAdapter(child: SizedBox(height: 32)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Device Card ──────────────────────────────────────────────────────────────

class _DeviceCard extends StatelessWidget {
  final Map<String, dynamic> device;
  const _DeviceCard({required this.device});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: orcaCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: kDarkBorder, width: 0.8),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  orcaRed.withValues(alpha: 0.2),
                  orcaGradEnd.withValues(alpha: 0.1),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(14),
            ),
            child:
                const Icon(Icons.laptop_mac_rounded, color: orcaRed, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  device['device_label']?.toString() ?? 'PC',
                  style: TextStyle(
                    color: orcaText,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  device['public_code']?.toString() ?? '-',
                  style: TextStyle(color: orcaMuted, fontSize: 12),
                ),
                Text(
                  device['platform']?.toString() ?? '-',
                  style: TextStyle(color: orcaMuted, fontSize: 11),
                ),
              ],
            ),
          ),
          StatusPill(device['status']?.toString() ?? 'unknown'),
        ],
      ),
    );
  }
}

// ─── Loan Card ────────────────────────────────────────────────────────────────

class _LoanCard extends StatelessWidget {
  final Map<String, dynamic> loan;
  const _LoanCard({required this.loan});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: orcaCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: kDarkBorder, width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: orcaTeal.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.account_balance_rounded,
                    color: orcaTeal, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  tr('Mkopo wa Kompyuta', 'PC Financing'),
                  style: TextStyle(
                    color: orcaText,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
              ),
              StatusPill(loan['status']?.toString() ?? 'active'),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr('Salio', 'Balance'),
                      style: TextStyle(color: orcaMuted, fontSize: 11),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      money(loan['balance_amount']),
                      style: const TextStyle(
                        color: orcaRed,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr('Awamu', 'Installment'),
                      style: TextStyle(color: orcaMuted, fontSize: 11),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      money(loan['installment_amount']),
                      style: TextStyle(
                        color: orcaText,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
