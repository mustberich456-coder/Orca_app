/// ORCA Financing - Customers Controller (Admin Users)
library orca_frontend.features.customers.controllers.customers_controller;

import 'package:flutter/foundation.dart';
import 'package:orca_frontend/shared/models/shared_models.dart';
import 'package:orca_frontend/shared/services/api_service.dart';

/// Controller for admin customers/users management.
class CustomersController extends ChangeNotifier {
  CustomersController({required this.apiService});

  final ApiService apiService;

  final List<User> _users = [];
  final Set<String> _busyUserIds = {};
  final int _batchSize = 100;
  bool _loading = true;
  bool _moreLoading = false;
  bool _hasMore = true;
  String _filter = '';
  String? _error;

  bool get loading => _loading;
  bool get moreLoading => _moreLoading;
  bool get hasMore => _hasMore;
  String get filter => _filter;
  String? get error => _error;
  List<User> get users => _users;
  Set<String> get busyUserIds => _busyUserIds;

  String userIdOf(User user) => (user.id ?? user.userId ?? '').toString();

  String roleOf(User user) =>
      (user.role ?? 'customer').toString().toLowerCase();

  Future<void> load({bool reset = false}) async {
    if (reset) {
      _loading = true;
      _users.clear();
    } else {
      _moreLoading = true;
    }
    _error = null;
    notifyListeners();

    try {
      do {
        final result = await apiService.getAdminUsers(
          limit: _batchSize,
          offset: _users.length,
        );
        _users.addAll(result);
        _hasMore = result.length >= _batchSize;
        if (!reset) break;
      } while (_hasMore);
    } catch (e) {
      _error = e.toString();
    } finally {
      _loading = false;
      _moreLoading = false;
      notifyListeners();
    }
  }

  void setFilter(String value) {
    _filter = value;
    notifyListeners();
  }

  List<User> get filtered {
    final f = _filter.toLowerCase();
    return _users.where((user) {
      final combined = '${user.fullName ?? ''} ${user.phone ?? ''} '
              '${user.email ?? ''} ${user.role ?? ''}'
          .toLowerCase();
      return combined.contains(f);
    }).toList();
  }

  Future<void> changeRole(User user, String? role) async {
    if (role == null) return;
    final id = userIdOf(user);
    if (id.isEmpty || _busyUserIds.contains(id)) return;

    _busyUserIds.add(id);
    notifyListeners();
    try {
      await apiService.setAdminUserRole(id, role);
      final index = _users.indexWhere((u) => userIdOf(u) == id);
      if (index >= 0) {
        final existing = _users[index];
        _users[index] = User(
          id: existing.id,
          userId: existing.userId,
          fullName: existing.fullName,
          username: existing.username,
          phone: existing.phone,
          email: existing.email,
          role: role,
          avatarUrl: existing.avatarUrl,
          identityType: existing.identityType,
          identityNumberMasked: existing.identityNumberMasked,
        );
      }
    } catch (e) {
      _error = e.toString();
      rethrow;
    } finally {
      _busyUserIds.remove(id);
      notifyListeners();
    }
  }

  Future<void> deleteUser(User user) async {
    final id = userIdOf(user);
    if (id.isEmpty || _busyUserIds.contains(id)) return;

    _busyUserIds.add(id);
    notifyListeners();
    try {
      await apiService.deleteAdminUser(id);
      _users.removeWhere((u) => userIdOf(u) == id);
    } catch (e) {
      _error = e.toString();
      rethrow;
    } finally {
      _busyUserIds.remove(id);
      notifyListeners();
    }
  }
}
