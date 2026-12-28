/// ORCA Financing - Payments Controller
library orca_frontend.features.payments.controllers.payments_controller;

import 'package:flutter/foundation.dart';
import 'package:orca_frontend/shared/models/shared_models.dart';
import 'package:orca_frontend/shared/services/api_service.dart';

/// Controller for payment operations.
class PaymentsController extends ChangeNotifier {
  PaymentsController({required this.apiService});

  final ApiService apiService;

  List<Payment> _payments = [];
  List<Map<String, dynamic>> _activeLoans = [];
  bool _isLoading = true;
  bool _isSubmitting = false;
  String? _error;
  int? _selectedLoanId;

  bool get isLoading => _isLoading;
  bool get isSubmitting => _isSubmitting;
  String? get error => _error;
  List<Payment> get payments => _payments;
  List<Map<String, dynamic>> get activeLoans => _activeLoans;
  int? get selectedLoanId => _selectedLoanId;

  set selectedLoanId(int? value) {
    _selectedLoanId = value;
    notifyListeners();
  }

  double get selectedLoanBalance {
    final loan = _activeLoans.firstWhere(
      (l) => l['id'].toString() == _selectedLoanId?.toString(),
      orElse: () => {},
    );
    return loan.isNotEmpty
        ? double.tryParse(loan['balance_amount']?.toString() ?? '0') ?? 0
        : 0;
  }

  Future<void> loadPayments() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      _payments = await apiService.getPayments();
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadActiveLoans() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final loans = await apiService.getLoans();
      _activeLoans =
          loans.where((l) => l.isActive).map((l) => l.toMap()).toList();
      _selectedLoanId = _activeLoans.isNotEmpty
          ? int.tryParse(_activeLoans.first['id']?.toString() ?? '0')
          : null;
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<PaymentRequestResult?> submitPayment(String amountText) async {
    final amount = double.tryParse(amountText.trim());

    if (_selectedLoanId == null || amount == null || amount <= 0) {
      _error = 'Select a loan and enter a valid amount.';
      notifyListeners();
      return null;
    }

    if (amount > selectedLoanBalance) {
      _error = 'Amount exceeds the loan balance.';
      notifyListeners();
      return null;
    }

    _isSubmitting = true;
    _error = null;
    notifyListeners();
    try {
      final result = await apiService.requestPayment(_selectedLoanId!, amount);
      _error = null;
      return result;
    } catch (e) {
      _error = e.toString();
      return null;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<PaymentStatusResult> refreshPaymentStatus(String reference) =>
      apiService.getPaymentStatus(reference);

  void clearError() {
    _error = null;
    notifyListeners();
  }
}
