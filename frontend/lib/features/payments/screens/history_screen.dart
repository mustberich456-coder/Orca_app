/// ORCA Financing - Payment History Screen
library orca_frontend.features.payments.screens.history_screen;

import 'package:flutter/material.dart';
import 'package:orca_frontend/core/constants/app_constants.dart';
import 'package:orca_frontend/core/localization/language_notifier.dart';
import 'package:orca_frontend/core/network/api_client.dart';
import 'package:orca_frontend/core/utils/helpers.dart';
import 'package:orca_frontend/features/payments/controllers/payments_controller.dart';
import 'package:orca_frontend/shared/services/api_service.dart';
import 'package:orca_frontend/shared/services/session_service.dart';
import 'package:orca_frontend/shared/widgets/orca_card.dart';
import 'package:orca_frontend/shared/widgets/orca_logo.dart';
import 'package:orca_frontend/shared/widgets/section_title.dart';
import 'package:orca_frontend/shared/widgets/status_pill.dart';

/// Customer payment history screen.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  late final PaymentsController _controller;

  @override
  void initState() {
    super.initState();
    _controller = PaymentsController(
      apiService: ApiService(
        client: ApiClient(token: null, onUnauthorized: () {}),
        session: SessionService(),
      ),
    );
    _controller.loadPayments();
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
        onRefresh: _controller.loadPayments,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const OrcaLogo(size: 45),
            const SizedBox(height: 22),
            SectionTitle(
              tr('Historia ya malipo', 'Payment history'),
              subtitle: tr(
                'Rekodi za malipo ya akaunti yako.',
                'Payment records for your account.',
              ),
            ),
            const SizedBox(height: 20),
            if (_controller.isLoading)
              const Center(child: CircularProgressIndicator())
            else if (_controller.payments.isEmpty)
              OrcaCard(
                child: Text(
                  tr('Bado hakuna rekodi za malipo.',
                      'No payment records yet.'),
                  style: TextStyle(color: orcaMuted),
                ),
              )
            else
              ..._controller.payments.map((record) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: OrcaCard(
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(11),
                          decoration: BoxDecoration(
                            color: orcaRed.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.receipt_long,
                            color: orcaRed,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                money(record.amount),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                record.reference ?? '-',
                                style: const TextStyle(
                                  color: orcaMuted,
                                  fontSize: 11,
                                ),
                              ),
                              Text(
                                formatDate(record.createdAt),
                                style: const TextStyle(
                                  color: orcaMuted,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                        StatusPill(record.status ?? 'pending'),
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
