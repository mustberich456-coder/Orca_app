/// ORCA Financing - Payment Screen
library orca_frontend.features.payments.screens.payment_screen;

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
import 'package:orca_frontend/shared/widgets/primary_button.dart';
import 'package:orca_frontend/shared/widgets/section_title.dart';
import 'package:orca_frontend/shared/widgets/status_pill.dart';

/// Customer payment screen for submitting payment requests.
class PaymentScreen extends StatefulWidget {
  const PaymentScreen({super.key});

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  late final PaymentsController _controller;
  final amountController = TextEditingController();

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

    if (_controller.selectedLoanId == null ||
        amount == null ||
        amount <= 0) {
      showMessage(
        context,
        tr('Chagua mkopo na uweke kiasi sahihi.',
            'Select a loan and enter a valid amount.'),
      );
      return;
    }

    if (amount > _controller.selectedLoanBalance) {
      showMessage(
        context,
        tr('Kiasi kimezidi salio la mkopo.',
            'Amount exceeds the loan balance.'),
      );
      return;
    }

    final success = await _controller.submitPayment(amountController.text);

    if (!mounted) return;

    if (success) {
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          backgroundColor: const Color(0xFF191F27),
          title: Text(tr('Ombi la malipo', 'Payment request')),
          content: Text(
            tr(
              'Ombi limehifadhiwa. Huu si uthibitisho wa malipo kukamilika.',
              'Request saved. This does not confirm a completed payment.',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(tr('FUNGA', 'CLOSE')),
            ),
          ],
        ),
      );
      amountController.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const OrcaLogo(size: 45),
          const SizedBox(height: 22),
          SectionTitle(
            tr('Lipa', 'Make a payment'),
            subtitle: tr(
              'Chagua mkopo na kiasi unachotaka kulipa.',
              'Select a loan and the amount you want to pay.',
            ),
          ),
          const SizedBox(height: 24),
          if (_controller.isLoading)
            const Center(child: CircularProgressIndicator())
          else if (_controller.activeLoans.isEmpty)
            OrcaCard(
              child: Text(
                tr(
                  'Hakuna mkopo unaoweza kulipia kwa sasa.',
                  'There are no active loans available for payment.',
                ),
                style: TextStyle(color: orcaMuted),
              ),
            )
          else ...[
            DropdownButtonFormField<int>(
              initialValue: _controller.selectedLoanId,
              dropdownColor: const Color(0xFF191F27),
              decoration: InputDecoration(
                labelText: tr('Chagua mkopo', 'Select loan'),
                prefixIcon: Icon(Icons.computer),
              ),
              items: _controller.activeLoans.map((loan) {
                final id = int.tryParse(loan['id']?.toString() ?? '0') ?? 0;
                return DropdownMenuItem(
                  value: id,
                  child: Text(
                    tr(
                      'Mkopo #$id - ${money(loan['balance_amount'])}',
                      'Loan #$id - ${money(loan['balance_amount'])}',
                    ),
                  ),
                );
              }).toList(),
              onChanged: (value) =>
                  _controller.selectedLoanId = value,
            ),
            const SizedBox(height: 18),
            TextField(
              controller: amountController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: tr('Kiasi (TZS)', 'Amount (TZS)'),
                prefixIcon: Icon(Icons.payments_outlined),
                hintText: tr('Weka kiasi', 'Enter amount'),
              ),
            ),
            const SizedBox(height: 22),
            PrimaryButton(
              label: tr('TUMA OMBI LA MALIPO', 'SUBMIT PAYMENT REQUEST'),
              icon: Icons.arrow_forward,
              loading: _controller.isSubmitting,
              onPressed: submitPayment,
            ),
            const SizedBox(height: 18),
            OrcaCard(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline, color: Colors.orangeAccent),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      tr(
                        'Ombi la malipo pekee halimaanishi kuwa pesa '
                            'zimepokelewa. Malipo yatathibitishwa baada ya '
                            'uthibitisho wa mtoa huduma.',
                        'A payment request does not mean funds have been '
                            'received. Payment is confirmed after provider '
                            'verification.',
                      ),
                      style: TextStyle(
                        color: orcaMuted,
                        height: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
