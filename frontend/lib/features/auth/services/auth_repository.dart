/// ORCA Financing - Auth Repository
library orca_frontend.features.auth.services.auth_repository;

import 'package:orca_frontend/shared/services/api_service.dart';
import 'package:orca_frontend/shared/services/session_service.dart'
    as shared_session;

/// Repository for authentication-related operations.
class AuthRepository {
  AuthRepository({
    required this.apiService,
    required this.sessionService,
  });

  final ApiService apiService;
  final shared_session.SessionService sessionService;

  /// Restores the session from persistent storage.
  Future<shared_session.Session> restoreSession() async {
    final s = await sessionService.restoreSession();
    return shared_session.Session(
      token: s.token,
      user: s.user,
    );
  }

  /// Logs in with phone and password.
  Future<void> login(String phone, String password) =>
      apiService.login(phone, password);

  /// Registers a new customer account.
  Future<void> register({
    required String fullName,
    required String phone,
    required String email,
    required String password,
  }) =>
      apiService.register(
        fullName: fullName,
        phone: phone,
        email: email,
        password: password,
      );

  /// Clears the session (logout).
  Future<void> logout() => sessionService.logout();
}

/// Re-exported session type for auth layer.
typedef Session = shared_session.Session;
