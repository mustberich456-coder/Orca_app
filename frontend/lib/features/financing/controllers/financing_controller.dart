/// ORCA Financing - Financing Controller (PC Registration)
library orca_frontend.features.financing.controllers.financing_controller;

import 'package:flutter/foundation.dart';
import 'package:orca_frontend/shared/models/shared_models.dart';
import 'package:orca_frontend/shared/services/api_service.dart';

/// Controller for PC registration and financing.
class FinancingController extends ChangeNotifier {
  FinancingController({required this.apiService});

  final ApiService apiService;

  bool _isLoading = false;
  String? _error;
  PcRegistrationResult? _result;

  bool get isLoading => _isLoading;
  String? get error => _error;
  PcRegistrationResult? get result => _result;

  Future<bool> submit({
    required String phone,
    required String deviceLabel,
    required String platform,
    required String identityType,
    required String identityNumber,
    required double principal,
    required double deposit,
    required double installment,
  }) async {
    _isLoading = true;
    _error = null;
    _result = null;
    notifyListeners();

    try {
      _result = await apiService.registerPC(
        phone: phone,
        deviceLabel: deviceLabel,
        platform: platform,
        identityType: identityType,
        identityNumber: identityNumber,
        principal: principal,
        deposit: deposit,
        installment: installment,
      );
      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void clearResult() {
    _result = null;
    notifyListeners();
  }

  @override
  void dispose() {
    super.dispose();
  }
}
