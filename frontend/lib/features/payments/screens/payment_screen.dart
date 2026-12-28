/// ORCA Financing - Payment Screen
library orca_frontend.features.payments.screens.payment_screen;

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
import 'package:orca_frontend/shared/widgets/primary_button.dart';
import 'package:url_launcher/url_launcher.dart';

class PaymentScreen extends StatefulWidget {
  const PaymentScreen({super.key});

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  late final PaymentsController _controller;
  final amountController = TextEditingController();
  String? _paymentReference;
  String? _paymentStatus;

  @override
  void initState() {
    super.initState();
    _controller = PaymentsController(
      apiService: ApiService(
        client: ApiClient(token: null, onUnauthorized: () {}),
        session: SessionService(),
      ),
    );
    _controller.loadActiveLoans();
  }

  @override
  void dispose() {
    _controller.dispose();
    amountController.dispose();
    super.dispose();
  }

  Future<void> submitPayment() async {
    final amount = double.tryParse(amountController.text.trim());
    if (_controller.selectedLoanId == null || amount == null || amount <= 0) {
      showMessage(
          context,
          tr('Chagua mkopo na uweke kiasi sahihi.',
              'Select a loan and enter a valid amount.'));
      return;
    }
    if (amount > _controller.selectedLoanBalance) {
      showMessage(
          context,
          tr('Kiasi kimezidi salio la mkopo.',
              'Amount exceeds the loan balance.'));
      return;
    }
    final payment = await _controller.submitPayment(amountController.text);
    if (!mounted) return;
    if (payment == null) {
      if (_controller.error != null) showMessage(context, _controller.error!);
      return;
    }
    setState(() {
      _paymentReference = payment.reference;
      _paymentStatus = payment.status;
    });
    amountController.clear();
    final paymentUrl = payment.redirectUrl;
    if (paymentUrl == null || paymentUrl.isEmpty) {
      showMessage(
          context, tr('Kiungo cha malipo hakipo.', 'Payment URL is missing.'));
      return;
    }
    try {
      final opened = await launchUrl(Uri.parse(paymentUrl),
          mode: LaunchMode.externalApplication);
      if (!opened && mounted) {
        showMessage(context,
            tr('Imeshindwa kufungua Pesapal.', 'Could not open Pesapal.'));
      }
    } catch (error) {
      if (mounted) showMessage(context, readableError(error));
    }
  }

  Future<void> refreshPaymentStatus() async {
    final reference = _paymentReference;
    if (reference == null) return;
    try {
      final result = await _controller.refreshPaymentStatus(reference);
      if (mounted) {
        setState(() => _paymentStatus = result.status);
        if (result.status == 'completed') await _controller.loadActiveLoans();
      }
    } catch (error) {
      if (mounted) showMessage(context, readableError(error));
    }
  }

  @override
  Widget build(BuildContext context) {
    watchAppLanguage(context);
    return Scaffold(
      backgroundColor: orcaBlack,
      body: SafeArea(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) => CustomScrollView(
            slivers: [
              // ── Header ───────────────────────────────────────────────
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(22, 22, 22, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr('Lipa', 'Make Payment'),
                        style: TextStyle(
                          color: orcaText,
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        tr('Chagua mkopo na kiasi unachotaka kulipa.',
                            'Select a loan and amount to pay.'),
                        style: TextStyle(color: orcaMuted, fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ),

              const SliverToBoxAdapter(child: SizedBox(height: 24)),

              if (_controller.isLoading)
                const SliverFillRemaining(
                  child: Center(
                    child: CircularProgressIndicator(color: orcaRed),
                  ),
                )
              else if (_controller.error != null)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 22),
                    child: OrcaCard(
                      color: orcaCard,
                      child: Text(_controller.error!,
                          style: TextStyle(color: orcaMutedLight)),
                    ),
                  ),
                )
              else if (_controller.activeLoans.isEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 22),
                    child: OrcaCard(
                      color: orcaCard,
                      child: Column(
                        children: [
                          const Icon(Icons.check_circle_outline_rounded,
                              color: orcaTeal, size: 44),
                          const SizedBox(height: 10),
                          Text(
                            tr('Hakuna mkopo unaoweza kulipia kwa sasa.',
                                'No active loans available for payment.'),
                            style: TextStyle(color: orcaMuted),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else ...[
                // ── Loan selector ───────────────────────────────────
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 22),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tr('Chagua Mkopo', 'Select Loan'),
                          style: TextStyle(
                            color: orcaMutedLight,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Theme(
                          data: Theme.of(context)
                              .copyWith(canvasColor: orcaCardAlt),
                          child: DropdownButtonFormField<int>(
                            initialValue: _controller.selectedLoanId,
                            dropdownColor: orcaCardAlt,
                            style: TextStyle(color: orcaText, fontSize: 14),
                            decoration: InputDecoration(
                              prefixIcon: Icon(Icons.computer_rounded,
                                  color: orcaMuted),
                              hintText: tr('Chagua mkopo', 'Select a loan'),
                            ),
                            items: _controller.activeLoans.map((loan) {
                              final id =
                                  int.tryParse(loan['id']?.toString() ?? '0') ??
                                      0;
                              return DropdownMenuItem(
                                value: id,
                                child: Text(
                                  tr('Mkopo #$id  •  ${money(loan['balance_amount'])}',
                                      'Loan #$id  •  ${money(loan['balance_amount'])}'),
                                ),
                              );
                            }).toList(),
                            onChanged: (v) => _controller.selectedLoanId = v,
                          ),
                        ),

                        const SizedBox(height: 20),

                        Text(
                          tr('Kiasi (TZS)', 'Amount (TZS)'),
                          style: TextStyle(
                            color: orcaMutedLight,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: amountController,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          style: TextStyle(color: orcaText, fontSize: 18),
                          decoration: InputDecoration(
                            hintText: '0.00',
                            prefixIcon: Icon(Icons.attach_money_rounded,
                                color: orcaMuted),
                          ),
                        ),

                        const SizedBox(height: 28),

                        PrimaryButton(
                          label: tr('ENDELEA NA MALIPO', 'CONTINUE TO PAYMENT'),
                          icon: Icons.arrow_forward_rounded,
                          loading: _controller.isSubmitting,
                          onPressed: submitPayment,
                        ),

                        const SizedBox(height: 18),

                        // ── Disclaimer ──────────────────────────────
                        OrcaCard(
                          color: orcaCard,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFB84C)
                                      .withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(Icons.info_outline_rounded,
                                    color: Color(0xFFFFB84C), size: 18),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  tr(
                                    'Ombi la malipo pekee halimaanishi kuwa pesa '
                                        'zimepokelewa. Malipo yatathibitishwa '
                                        'baada ya uthibitisho wa mtoa huduma.',
                                    'A payment request does not confirm receipt. '
                                        'Payment is confirmed after provider '
                                        'verification.',
                                  ),
                                  style: TextStyle(
                                    color: orcaMutedLight,
                                    fontSize: 12,
                                    height: 1.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],

              // ── Payment Status Card ───────────────────────────────
              if (_paymentReference != null)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(22, 14, 22, 0),
                    child: OrcaCard(
                      color: orcaCard,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: orcaTeal.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(
                                    Icons.check_circle_outline_rounded,
                                    color: orcaTeal,
                                    size: 18),
                              ),
                              const SizedBox(width: 10),
                              Text(
                                tr('Hali ya Malipo', 'Payment Status'),
                                style: TextStyle(
                                  color: orcaText,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            '${tr('Rejea', 'Reference')}: $_paymentReference',
                            style:
                                TextStyle(color: orcaMutedLight, fontSize: 12),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${tr('Hali', 'Status')}: ${_paymentStatus ?? 'pending'}',
                            style: TextStyle(color: orcaText, fontSize: 13),
                          ),
                          const SizedBox(height: 10),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton.icon(
                              onPressed: refreshPaymentStatus,
                              icon: const Icon(Icons.refresh_rounded,
                                  color: orcaRed, size: 18),
                              label: Text(
                                tr('ANGALIA HALI', 'CHECK STATUS'),
                                style: const TextStyle(color: orcaRed),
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
          ),
        ),
      ),
    );
  }
}
