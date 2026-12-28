/// ORCA Financing - Payment History Screen
library orca_frontend.features.payments.screens.history_screen;

import 'package:material_ui/material_ui.dart';
import 'package:orca_frontend/core/constants/app_constants.dart';
import 'package:orca_frontend/core/localization/language_notifier.dart';
import 'package:orca_frontend/core/localization/language_scope.dart';
import 'package:orca_frontend/core/network/api_client.dart';
import 'package:orca_frontend/core/utils/helpers.dart';
import 'package:orca_frontend/features/payments/controllers/payments_controller.dart';
import 'package:orca_frontend/shared/services/api_service.dart';
import 'package:orca_frontend/shared/services/session_service.dart';
import 'package:orca_frontend/shared/widgets/orca_card.dart';
import 'package:orca_frontend/shared/widgets/status_pill.dart';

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
    watchAppLanguage(context);
    return Scaffold(
      backgroundColor: orcaBlack,
      body: SafeArea(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) => RefreshIndicator(
            onRefresh: _controller.loadPayments,
            color: orcaRed,
            backgroundColor: orcaCard,
            child: CustomScrollView(
              slivers: [
                // ── Header ─────────────────────────────────────────────
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(22, 22, 22, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tr('Historia', 'History'),
                          style: TextStyle(
                            color: orcaText,
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          tr('Rekodi za malipo yako yote.',
                              'All your payment records.'),
                          style: TextStyle(color: orcaMuted, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ),

                const SliverToBoxAdapter(child: SizedBox(height: 20)),

                // ── Filter tabs (Month / Week / Only) ──────────────────
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 22),
                    child: Row(
                      children: [
                        _FilterChip(
                            label: tr('Mwezi', 'Month'), selected: true),
                        const SizedBox(width: 10),
                        _FilterChip(label: tr('Wiki', 'Week'), selected: false),
                        const SizedBox(width: 10),
                        _FilterChip(label: tr('Leo', 'Today'), selected: false),
                      ],
                    ),
                  ),
                ),

                const SliverToBoxAdapter(child: SizedBox(height: 20)),

                // ── Content ─────────────────────────────────────────────
                if (_controller.isLoading)
                  const SliverFillRemaining(
                    child: Center(
                      child: CircularProgressIndicator(color: orcaRed),
                    ),
                  )
                else if (_controller.payments.isEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 22),
                      child: OrcaCard(
                        color: orcaCard,
                        child: Column(
                          children: [
                            Icon(Icons.receipt_outlined,
                                color: orcaMuted, size: 44),
                            const SizedBox(height: 12),
                            Text(
                              tr('Bado hakuna rekodi za malipo.',
                                  'No payment records yet.'),
                              style: TextStyle(color: orcaMuted, fontSize: 14),
                              textAlign: TextAlign.center,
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
                          final record = _controller.payments[i];
                          final isIn = (record.status ?? '') == 'completed';
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: orcaCard,
                                borderRadius: BorderRadius.circular(18),
                                border:
                                    Border.all(color: kDarkBorder, width: 0.8),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(11),
                                    decoration: BoxDecoration(
                                      color: isIn
                                          ? orcaTeal.withValues(alpha: 0.15)
                                          : orcaRed.withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: Icon(
                                      isIn
                                          ? Icons.arrow_downward_rounded
                                          : Icons.arrow_upward_rounded,
                                      color: isIn ? orcaTeal : orcaRed,
                                      size: 20,
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          money(record.amount),
                                          style: TextStyle(
                                            color: orcaText,
                                            fontWeight: FontWeight.w700,
                                            fontSize: 16,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          record.reference ?? '-',
                                          style: TextStyle(
                                            color: orcaMuted,
                                            fontSize: 11,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        Text(
                                          formatDate(record.createdAt),
                                          style: TextStyle(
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
                        },
                        childCount: _controller.payments.length,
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

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  const _FilterChip({required this.label, required this.selected});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: selected ? orcaRed : orcaCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: selected ? orcaRed : kDarkBorder,
          width: 0.8,
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: selected ? Colors.white : orcaMuted,
          fontSize: 13,
          fontWeight: selected ? FontWeight.w700 : FontWeight.normal,
        ),
      ),
    );
  }
}
