/// ORCA Financing - Session Service
///
/// Manages authentication session state (token + user) persisted in
/// [SharedPreferences]. Used by the API client and auth flow.
library orca_frontend.shared.services.session_service;

import 'dart:convert';
import 'package:orca_frontend/core/storage/shared_prefs.dart';
import 'package:orca_frontend/core/utils/helpers.dart';
import 'package:orca_frontend/shared/models/shared_models.dart';

/// Current authentication session.
class Session {
  const Session({
    required this.token,
    required this.user,
  });

  final String? token;
  final Map<String, dynamic>? user;

  bool get isAuthenticated => token != null && user != null;
}

/// Service for restoring, saving, and clearing the user session.
class SessionService {
  SessionService();

  /// Restores the session from persistent storage.
  ///
  /// Returns a [Session] with null fields if no valid session exists.
  Future<Session> restoreSession() async {
    final prefs = StorageService.instance;
    final token = prefs.getToken();

    Map<String, dynamic>? user;
    final savedUser = prefs.getUserJson();
    if (savedUser != null) {
      try {
        user = toMap(jsonDecode(savedUser));
      } catch (_) {
        user = null;
      }
    }

    if (token == null || user == null) {
      return const Session(token: null, user: null);
    }

    return Session(token: token, user: user);
  }

  /// Saves the session to memory and persistent storage.
  Future<void> saveSession(String newToken, Map<String, dynamic> newUser) async {
    final prefs = StorageService.instance;
    await prefs.setToken(newToken);
    await prefs.setUserJson(jsonEncode(newUser));
  }

  /// Clears the session from memory and persistent storage.
  Future<void> logout() async {
    final prefs = StorageService.instance;
    await prefs.clearSession();
  }
}
