/// ORCA Financing - Admin Home
library orca_frontend.features.dashboard.screens.admin_home;

import 'package:material_ui/material_ui.dart';
import 'package:orca_frontend/core/constants/app_constants.dart';
import 'package:orca_frontend/core/localization/language_notifier.dart';
import 'package:orca_frontend/core/localization/language_scope.dart';
import 'package:orca_frontend/features/customers/screens/admin_users.dart';
import 'package:orca_frontend/features/dashboard/screens/admin_overview.dart';
import 'package:orca_frontend/features/devices/screens/admin_devices.dart';
import 'package:orca_frontend/features/financing/screens/admin_register_pc.dart';
import 'package:orca_frontend/features/payments/screens/admin_transactions.dart';
import 'package:orca_frontend/features/auth/screens/login_screen.dart';
import 'package:orca_frontend/shared/services/session_service.dart';

class AdminHome extends StatefulWidget {
  const AdminHome({super.key});

  @override
  State<AdminHome> createState() => _AdminHomeState();
}

class _AdminHomeState extends State<AdminHome> {
  int _selectedIndex = 0;

  List<Widget> get _pages => [
        AdminOverview(onLogout: _logout),
        AdminUsersPage(onLogout: _logout),
        AdminDevicesPage(onLogout: _logout),
        AdminTransactionsPage(onLogout: _logout),
        AdminRegisterPC(onLogout: _logout),
      ];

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
    watchAppLanguage(context);
    return Scaffold(
      backgroundColor: orcaBlack,
      body: IndexedStack(index: _selectedIndex, children: _pages),
      bottomNavigationBar: _OrcaAdminNavBar(
        selectedIndex: _selectedIndex,
        onTap: (i) => setState(() => _selectedIndex = i),
      ),
    );
  }
}

/// Custom bottom navigation bar styled like a dark fintech app.
class _OrcaAdminNavBar extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onTap;

  const _OrcaAdminNavBar({
    required this.selectedIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final items = [
      _NavItem(
          icon: Icons.grid_view_rounded, label: tr('Dashibodi', 'Dashboard')),
      _NavItem(
          icon: Icons.people_alt_outlined, label: tr('Watumiaji', 'Users')),
      _NavItem(icon: Icons.devices_outlined, label: tr('Vifaa', 'Devices')),
      _NavItem(
          icon: Icons.receipt_long_outlined, label: tr('Malipo', 'Payments')),
      _NavItem(
          icon: Icons.add_circle_outline_rounded,
          label: tr('Sajili', 'Register')),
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
            children: [
              ...List.generate(items.length, (i) {
                final item = items[i];
                final selected = i == selectedIndex;
                return Expanded(
                  child: GestureDetector(
                    onTap: () => onTap(i),
                    behavior: HitTestBehavior.opaque,
                    child: AnimatedContainer(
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
                          Icon(
                            item.icon,
                            color: selected ? orcaRed : orcaMuted,
                            size: 22,
                          ),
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
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ],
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
