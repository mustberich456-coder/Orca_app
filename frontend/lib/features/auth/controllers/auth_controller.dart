/// ORCA Financing - Auth Controller
library orca_frontend.features.auth.controllers.auth_controller;

import 'package:flutter/foundation.dart';
import 'package:orca_frontend/features/auth/services/auth_repository.dart';
import 'package:orca_frontend/shared/models/shared_models.dart';

/// State of the authentication flow.
class AuthController extends ChangeNotifier {
  AuthController({
    required this.restoreSessionUseCase,
    required this.loginUseCase,
    required this.registerUseCase,
    required this.logoutUseCase,
  });

  final RestoreSessionUseCase restoreSessionUseCase;
  final LoginUseCase loginUseCase;
  final RegisterUseCase registerUseCase;
  final LogoutUseCase logoutUseCase;

  bool _isLoading = false;
  String? _error;
  Session? _session;

  bool get isLoading => _isLoading;
  String? get error => _error;
  Session? get session => _session;
  bool get isAuthenticated => _session?.isAuthenticated ?? false;

  set error(String? value) {
    _error = value;
    notifyListeners();
  }

  Future<void> initialize() async {
    _isLoading = true;
    notifyListeners();
    try {
      _session = await restoreSessionUseCase.call();
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> login(String phone, String password) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      await loginUseCase.call(phone, password);
      _session = await restoreSessionUseCase.call();
      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> register({
    required String fullName,
    required String phone,
    required String email,
    required String password,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      await registerUseCase.call(
        fullName: fullName,
        phone: phone,
        email: email,
        password: password,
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

  Future<void> logout() async {
    await logoutUseCase.call();
    _session = null;
    notifyListeners();
  }
}

/// Use case: restore session
class RestoreSessionUseCase {
  RestoreSessionUseCase({required this.authRepository});
  final AuthRepository authRepository;
  Future<Session> call() => authRepository.restoreSession();
}

/// Use case: login
class LoginUseCase {
  LoginUseCase({required this.authRepository});
  final AuthRepository authRepository;
  Future<void> call(String phone, String password) =>
      authRepository.login(phone, password);
}

/// Use case: register
class RegisterUseCase {
  RegisterUseCase({required this.authRepository});
  final AuthRepository authRepository;
  Future<void> call({
    required String fullName,
    required String phone,
    required String email,
    required String password,
  }) =>
      authRepository.register(
        fullName: fullName,
        phone: phone,
        email: email,
        password: password,
      );
}

/// Use case: logout
class LogoutUseCase {
  LogoutUseCase({required this.authRepository});
  final AuthRepository authRepository;
  Future<void> call() => authRepository.logout();
}
