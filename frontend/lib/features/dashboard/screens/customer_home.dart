/// ORCA Financing - Customer Home Screen
library orca_frontend.features.dashboard.screens.customer_home;

import 'package:flutter/material.dart';
import 'package:orca_frontend/core/constants/app_constants.dart';
import 'package:orca_frontend/core/localization/language_notifier.dart';
import 'package:orca_frontend/core/network/api_client.dart';
import 'package:orca_frontend/core/utils/helpers.dart';
import 'package:orca_frontend/features/dashboard/controllers/dashboard_controller.dart';
import 'package:orca_frontend/shared/services/api_service.dart';
import 'package:orca_frontend/shared/services/session_service.dart';
import 'package:orca_frontend/shared/widgets/orca_card.dart';
import 'package:orca_frontend/shared/widgets/orca_logo.dart';
import 'package:orca_frontend/shared/widgets/section_title.dart';
import 'package:orca_frontend/shared/widgets/status_pill.dart';

/// Customer home screen showing devices, loans, and outstanding balance.
class CustomerHome extends StatefulWidget {
  const CustomerHome({super.key});

  @override
  State<CustomerHome> createState() => _CustomerHomeState();
}

class _CustomerHomeState extends State<CustomerHome> {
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

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: RefreshIndicator(
        onRefresh: _controller.loadCustomerData,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Row(
              children: [
                const OrcaLogo(size: 44),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'ORCA FINANCING',
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: _controller.loadCustomerData,
                  icon: const Icon(Icons.refresh, color: orcaRed),
                ),
              ],
            ),
            const SizedBox(height: 28),
            Text(
              tr('Habari, Mteja', 'Hello, Customer'),
              style: const TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              tr(
                'Huu hapa ni muhtasari wa fedha zako.',
                'Here is your financing overview.',
              ),
              style: TextStyle(color: orcaMuted),
            ),
            const SizedBox(height: 24),
            OrcaCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr('JUMLA YA DENI LILILOSALIA', 'TOTAL OUTSTANDING'),
                    style: TextStyle(
                      color: orcaMuted,
                      fontSize: 11,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    money(_controller.totalBalance),
                    style: const TextStyle(
                      fontSize: 29,
                      color: orcaRed,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 15),
                  Row(
                    children: [
                      const Icon(
                        Icons.account_balance_wallet_outlined,
                        color: orcaRed,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        tr(
                          'Mikopo ${_controller.loans.length}',
                          '${_controller.loans.length} loan record(s)',
                        ),
                        style: const TextStyle(color: orcaMuted),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 25),
            SectionTitle(
              tr('Vifaa vyangu', 'My devices'),
              subtitle: tr(
                'Kompyuta zilizosajiliwa kwenye akaunti yako.',
                'PCs registered to your account.',
              ),
            ),
            const SizedBox(height: 14),
            if (_controller.isLoading)
              const Center(child: CircularProgressIndicator())
            else if (_controller.devices.isEmpty)
              OrcaCard(
                child: Text(
                  tr(
                    'Bado hakuna kompyuta iliyosajiliwa kwenye akaunti yako.',
                    'No PC is registered to your account yet.',
                  ),
                  style: TextStyle(color: orcaMuted),
                ),
              )
            else
              ..._controller.devices.map((device) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: OrcaCard(
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: orcaRed.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(13),
                          ),
                          child: const Icon(
                            Icons.laptop_mac,
                            color: orcaRed,
                          ),
                        ),
                        const SizedBox(width: 13),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                device['device_label']?.toString() ?? 'PC',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                device['public_code']?.toString() ?? '-',
                                style: const TextStyle(
                                  color: orcaMuted,
                                  fontSize: 12,
                                ),
                              ),
                              Text(
                                device['platform']?.toString() ?? '-',
                                style: const TextStyle(
                                  color: orcaMuted,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                        StatusPill(
                          device['status']?.toString() ?? 'unknown',
                        ),
                      ],
                    ),
                  ),
                );
              }),
            const SizedBox(height: 22),
            SectionTitle(tr('Mikopo yangu', 'My loans')),
            const SizedBox(height: 14),
            if (!_controller.isLoading && _controller.loans.isEmpty)
              OrcaCard(
                child: Text(
                  tr('Hakuna mkopo uliosajiliwa kwa sasa.',
                      'No loans registered yet.'),
                  style: TextStyle(color: orcaMuted),
                ),
              ),
            ..._controller.loans.map((loan) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: OrcaCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              tr('Mkopo wa kompyuta', 'PC Financing'),
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                          StatusPill(
                            loan['status']?.toString() ?? 'active',
                          ),
                        ],
                      ),
                      const SizedBox(height: 13),
                      Text(
                        money(loan['balance_amount']),
                        style: const TextStyle(
                          color: orcaRed,
                          fontSize: 23,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        tr('Salio lililosalia', 'Remaining balance'),
                        style: TextStyle(color: orcaMuted, fontSize: 12),
                      ),
                      const Divider(height: 25, color: Color(0xFF303944)),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            tr('Kiasi cha awamu', 'Installment'),
                            style: TextStyle(color: orcaMuted),
                          ),
                          Text(money(loan['installment_amount'])),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}
