/// ORCA Financing - Admin Transactions Screen
library orca_frontend.features.payments.screens.admin_transactions;

import 'package:material_ui/material_ui.dart';
import 'package:orca_frontend/core/constants/app_constants.dart';
import 'package:orca_frontend/core/localization/language_notifier.dart';
import 'package:orca_frontend/core/localization/language_scope.dart';
import 'package:orca_frontend/core/network/api_client.dart';
import 'package:orca_frontend/core/utils/helpers.dart';
import 'package:orca_frontend/features/search/screens/admin_search_results.dart';
import 'package:orca_frontend/shared/models/shared_models.dart';
import 'package:orca_frontend/shared/services/api_service.dart';
import 'package:orca_frontend/shared/services/session_service.dart';
import 'package:orca_frontend/shared/widgets/orca_card.dart';
import 'package:orca_frontend/shared/widgets/admin_logout_button.dart';
import 'package:orca_frontend/shared/widgets/status_pill.dart';

class AdminTransactionsPage extends StatefulWidget {
  const AdminTransactionsPage({super.key, this.onLogout});

  final VoidCallback? onLogout;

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
    watchAppLanguage(context);
    final list = _transactions.where((t) {
      final combined = '${t.amount ?? ''} ${t.reference ?? ''} '
              '${t.phone ?? ''} ${t.fullName ?? ''} '
              '${t.status ?? ''}'
          .toLowerCase();
      return combined.contains(filter.toLowerCase());
    }).toList();

    return Scaffold(
      backgroundColor: orcaBlack,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _load,
          color: orcaRed,
          backgroundColor: orcaCard,
          child: CustomScrollView(
            slivers: [
              // ── Header ───────────────────────────────────────────────
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(22, 22, 22, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tr('Miamala', 'Transactions'),
                              style: TextStyle(
                                color: orcaText,
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              tr('Miamala yote iliyofanyika',
                                  'All processed transactions'),
                              style: TextStyle(color: orcaMuted, fontSize: 13),
                            ),
                          ],
                        ),
                      ),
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
                      if (widget.onLogout != null)
                        AdminLogoutButton(onPressed: widget.onLogout!),
                    ],
                  ),
                ),
              ),

              // ── Summary Pill ─────────────────────────────────────────
              if (!loading)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(22, 16, 22, 0),
                    child: OrcaCard(
                      color: orcaCard,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 18, vertical: 14),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: orcaRed.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(Icons.receipt_long_rounded,
                                color: orcaRed, size: 20),
                          ),
                          const SizedBox(width: 14),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${list.length}',
                                style: TextStyle(
                                  color: orcaText,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 20,
                                ),
                              ),
                              Text(
                                tr('Miamala iliyopatikana',
                                    'Transactions found'),
                                style:
                                    TextStyle(color: orcaMuted, fontSize: 12),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

              // ── Filter Field ─────────────────────────────────────────
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(22, 16, 22, 4),
                  child: TextField(
                    onChanged: (v) => setState(() => filter = v),
                    style: TextStyle(color: orcaText),
                    decoration: InputDecoration(
                      hintText:
                          tr('Chuja miamala...', 'Filter transactions...'),
                      prefixIcon: Icon(Icons.search, color: orcaMuted),
                    ),
                  ),
                ),
              ),

              const SliverToBoxAdapter(child: SizedBox(height: 10)),

              // ── List ─────────────────────────────────────────────────
              if (loading)
                const SliverFillRemaining(
                  child: Center(
                    child: CircularProgressIndicator(color: orcaRed),
                  ),
                )
              else if (list.isEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 22),
                    child: OrcaCard(
                      color: orcaCard,
                      child: Center(
                        child: Column(
                          children: [
                            Icon(Icons.receipt_outlined,
                                color: orcaMuted, size: 40),
                            const SizedBox(height: 10),
                            Text(
                              tr('Hakuna muamala.', 'No transactions found.'),
                              style: TextStyle(color: orcaMuted),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 22),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, i) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _TransactionRow(t: list[i]),
                      ),
                      childCount: list.length,
                    ),
                  ),
                ),

              const SliverToBoxAdapter(child: SizedBox(height: 32)),
            ],
          ),
        ),
      ),
    );
  }
}

class _TransactionRow extends StatelessWidget {
  final Payment t;
  const _TransactionRow({required this.t});

  @override
  Widget build(BuildContext context) {
    final isPositive = (t.status ?? '') == 'completed';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: orcaCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: kDarkBorder, width: 0.8),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: isPositive
                  ? orcaTeal.withValues(alpha: 0.15)
                  : orcaRed.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              isPositive
                  ? Icons.arrow_downward_rounded
                  : Icons.receipt_long_rounded,
              color: isPositive ? orcaTeal : orcaRed,
              size: 20,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  money(t.amount),
                  style: TextStyle(
                    color: orcaText,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  t.reference ?? '-',
                  style: TextStyle(color: orcaMuted, fontSize: 12),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  '${t.phone ?? t.fullName ?? ''} • ${formatDate(t.createdAt)}',
                  style: TextStyle(color: orcaMuted, fontSize: 11),
                ),
              ],
            ),
          ),
          StatusPill(t.status ?? 'pending'),
        ],
      ),
    );
  }
}
