/// ORCA Financing - Admin Register PC Screen
library orca_frontend.features.financing.screens.admin_register_pc;

import 'package:material_ui/material_ui.dart';
import 'package:orca_frontend/core/constants/app_constants.dart';
import 'package:orca_frontend/core/localization/language_notifier.dart';
import 'package:orca_frontend/core/localization/language_scope.dart';
import 'package:orca_frontend/core/network/api_client.dart';
import 'package:orca_frontend/core/utils/helpers.dart';
import 'package:orca_frontend/features/financing/controllers/financing_controller.dart';
import 'package:orca_frontend/features/search/screens/admin_search_results.dart';
import 'package:orca_frontend/shared/services/api_service.dart';
import 'package:orca_frontend/shared/services/session_service.dart';
import 'package:orca_frontend/shared/widgets/admin_search_bar.dart';
import 'package:orca_frontend/shared/widgets/admin_logout_button.dart';
import 'package:orca_frontend/shared/widgets/primary_button.dart';
import 'package:orca_frontend/shared/widgets/section_title.dart';

/// Admin PC registration screen.
class AdminRegisterPC extends StatefulWidget {
  const AdminRegisterPC({super.key, this.onLogout});

  final VoidCallback? onLogout;

  @override
  State<AdminRegisterPC> createState() => _AdminRegisterPCState();
}

class _AdminRegisterPCState extends State<AdminRegisterPC> {
  final identitySectionKey = GlobalKey();
  final phoneController = TextEditingController();
  final identityNumberController = TextEditingController();
  final deviceController = TextEditingController();
  final principalController = TextEditingController();
  final depositController = TextEditingController();
  final installmentController = TextEditingController();

  late final FinancingController _controller;

  String platform = 'windows';
  String identityType = 'nida';
  bool loading = false;

  @override
  void initState() {
    super.initState();
    _controller = FinancingController(
      apiService: ApiService(
        client: ApiClient(token: null, onUnauthorized: () {}),
        session: SessionService(),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    phoneController.dispose();
    identityNumberController.dispose();
    deviceController.dispose();
    principalController.dispose();
    depositController.dispose();
    installmentController.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (identityNumberController.text.trim().isEmpty) {
      showMessage(
        context,
        tr(
          'Enter a NIDA or voter ID number.',
          'Enter a NIDA or voter ID number.',
        ),
      );
      return;
    }

    final principal = double.tryParse(principalController.text);
    final deposit = double.tryParse(depositController.text);
    final installment = double.tryParse(installmentController.text);

    if (phoneController.text.trim().isEmpty ||
        identityNumberController.text.trim().isEmpty ||
        deviceController.text.trim().isEmpty ||
        principal == null ||
        deposit == null ||
        installment == null) {
      showMessage(
        context,
        tr('Complete all fields correctly.', 'Complete all fields correctly.'),
      );
      return;
    }

    setState(() => loading = true);

    final success = await _controller.submit(
      phone: phoneController.text,
      deviceLabel: deviceController.text,
      platform: platform,
      identityType: identityType,
      identityNumber: identityNumberController.text,
      principal: principal,
      deposit: deposit,
      installment: installment,
    );

    if (!mounted) return;

    if (success) {
      final result = _controller.result;
      if (result != null) {
        final device = result.device;
        final loan = result.loan;
        final customer = result.customer;

        showDialog(
          context: context,
          builder: (_) => AlertDialog(
            backgroundColor: const Color(0xFF191F27),
            title: Text(tr('PC registered', 'PC registered')),
            content: Text(
              tr(
                'Customer: ${customer['full_name'] ?? '-'}\n'
                    'PC ID: ${device['pc_id'] ?? '-'}\n'
                    'Loan ID: ${loan['id'] ?? '-'}\n'
                    'Balance: ${money(loan['balance_amount'])}',
                'Customer: ${customer['full_name'] ?? '-'}\n'
                    'PC ID: ${device['pc_id'] ?? '-'}\n'
                    'Loan ID: ${loan['id'] ?? '-'}\n'
                    'Balance: ${money(loan['balance_amount'])}',
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(tr('DONE', 'DONE')),
              ),
            ],
          ),
        );
      }

      phoneController.clear();
      identityNumberController.clear();
      deviceController.clear();
      principalController.clear();
      depositController.clear();
      installmentController.clear();
    }

    setState(() => loading = false);
  }

  Widget amountField(String label, TextEditingController controller) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextField(
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: const Icon(Icons.payments_outlined),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    watchAppLanguage(context);
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Row(
            children: [
              Expanded(
                child: AdminSearchBar(
                  onSearch: (q) => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => AdminSearchResults(query: q),
                    ),
                  ),
                ),
              ),
              if (widget.onLogout != null)
                AdminLogoutButton(onPressed: widget.onLogout!),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: SectionTitle(
                  tr('Register new PC', 'Register new PC'),
                  subtitle: tr(
                    'Register a customer, device and loan.',
                    'Register a customer, device and loan.',
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ActionChip(
                avatar: const Icon(Icons.badge_outlined, size: 18),
                label: Text(tr('Identity', 'Identity')),
                onPressed: () {
                  final target = identitySectionKey.currentContext;
                  if (target != null) {
                    Scrollable.ensureVisible(
                      target,
                      duration: const Duration(milliseconds: 300),
                      alignment: 0.2,
                    );
                  }
                },
              ),
            ],
          ),
          const SizedBox(height: 22),
          Text(
            tr('CUSTOMER INFORMATION', 'CUSTOMER INFORMATION'),
            style: const TextStyle(
              color: orcaRed,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: phoneController,
            keyboardType: TextInputType.phone,
            decoration: InputDecoration(
              labelText: tr('Customer phone number', 'Customer phone number'),
              prefixIcon: const Icon(Icons.phone),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            key: identitySectionKey,
            children: [
              const Icon(Icons.badge_outlined, color: orcaRed),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  tr('CUSTOMER IDENTITY', 'CUSTOMER IDENTITY'),
                  style: const TextStyle(
                    color: orcaRed,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                avatar: const Icon(Icons.credit_card, size: 17),
                label: const Text('NIDA'),
                selected: identityType == 'nida',
                onSelected: (_) => setState(() => identityType = 'nida'),
              ),
              ChoiceChip(
                avatar: const Icon(Icons.how_to_vote_outlined, size: 17),
                label: Text(
                  tr('Voter ID', 'Voter ID'),
                ),
                selected: identityType == 'voter',
                onSelected: (_) => setState(() => identityType = 'voter'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: identityNumberController,
            textCapitalization: TextCapitalization.characters,
            decoration: InputDecoration(
              labelText: identityType == 'nida'
                  ? tr('NIDA number', 'NIDA number')
                  : tr(
                      'Voter ID number',
                      'Voter ID number',
                    ),
              prefixIcon: const Icon(Icons.numbers_outlined),
            ),
          ),
          const SizedBox(height: 22),
          Text(
            tr('DEVICE INFORMATION', 'DEVICE INFORMATION'),
            style: const TextStyle(
              color: orcaRed,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: deviceController,
            decoration: InputDecoration(
              labelText: tr('PC name / model', 'PC name / model'),
              prefixIcon: const Icon(Icons.laptop),
            ),
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            initialValue: platform,
            dropdownColor: const Color(0xFF191F27),
            decoration: InputDecoration(
              labelText: tr('Platform', 'Platform'),
              prefixIcon: const Icon(Icons.computer),
            ),
            items: [
              const DropdownMenuItem(value: 'windows', child: Text('Windows')),
              const DropdownMenuItem(value: 'linux', child: Text('Linux')),
              const DropdownMenuItem(value: 'android', child: Text('Android')),
              DropdownMenuItem(
                value: 'other',
                child: Text(tr('Other', 'Other')),
              ),
            ],
            onChanged: (value) {
              if (value != null) setState(() => platform = value);
            },
          ),
          const SizedBox(height: 22),
          Text(
            tr('LOAN INFORMATION', 'LOAN INFORMATION'),
            style: const TextStyle(
              color: orcaRed,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 12),
          amountField(tr('Principal amount (TZS)', 'Principal amount (TZS)'),
              principalController),
          amountField(tr('Deposit amount (TZS)', 'Deposit amount (TZS)'),
              depositController),
          amountField(
              tr('Installment amount (TZS)', 'Installment amount (TZS)'),
              installmentController),
          const SizedBox(height: 10),
          PrimaryButton(
            label: tr('REGISTER PC & CREATE LOAN', 'REGISTER PC & CREATE LOAN'),
            icon: Icons.add_circle_outline,
            loading: loading,
            onPressed: submit,
          ),
          const SizedBox(height: 18),
          Text(
            tr(
              'The customer must have an ORCA account before a PC can be registered.',
              'The customer must have an ORCA account before a PC can be registered.',
            ),
            style: TextStyle(color: orcaMuted, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
