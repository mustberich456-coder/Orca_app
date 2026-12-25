/// ORCA Financing - Dashboard Controller
library orca_frontend.features.dashboard.controllers.dashboard_controller;

import 'package:flutter/foundation.dart';
import 'package:orca_frontend/shared/models/shared_models.dart';
import 'package:orca_frontend/shared/services/api_service.dart';
import 'package:orca_frontend/shared/services/session_service.dart';

/// Controller for dashboard screens (customer home and admin overview).
class DashboardController extends ChangeNotifier {
  DashboardController({required this.apiService});

  final ApiService apiService;

  bool _isLoading = true;
  String? _error;
  List<Map<String, dynamic>> _devices = [];
  List<Map<String, dynamic>> _loans = [];
  AdminSummary? _summary;

  bool get isLoading => _isLoading;
  String? get error => _error;
  List<Map<String, dynamic>> get devices => _devices;
  List<Map<String, dynamic>> get loans => _loans;
  AdminSummary? get summary => _summary;

  double get totalBalance {
    return _loans.fold<double>(
      0,
      (sum, item) => sum + (item['balance_amount'] != null
          ? double.tryParse(item['balance_amount'].toString()) ?? 0
          : 0),
    );
  }

  Future<void> loadCustomerData() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final results = await Future.wait([
        apiService.getDevices(),
        apiService.getLoans(),
      ]);
      _devices = (results[0] as List<Device>).map((d) => d.toMap()).toList();
      _loans = (results[1] as List<Loan>).map((l) => l.toMap()).toList();
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadAdminSummary() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      _summary = await apiService.getAdminSummary();
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
