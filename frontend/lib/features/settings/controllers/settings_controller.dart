/// ORCA Financing - Settings Controller (Profile)
library orca_frontend.features.settings.controllers.settings_controller;

import 'package:flutter/foundation.dart';
import 'package:orca_frontend/shared/services/session_service.dart';

/// Controller for profile/settings screen.
class SettingsController extends ChangeNotifier {
  SettingsController({required this.sessionService});

  final SessionService sessionService;

  Map<String, dynamic> _user = {};
  bool _isLoggingOut = false;

  Map<String, dynamic> get user => _user;
  bool get isLoggingOut => _isLoggingOut;

  Future<void> loadUser() async {
    final session = await sessionService.restoreSession();
    _user = session.user ?? {};
    notifyListeners();
  }

  Future<void> logout() async {
    _isLoggingOut = true;
    notifyListeners();
    await sessionService.logout();
    _isLoggingOut = false;
    notifyListeners();
  }
}
