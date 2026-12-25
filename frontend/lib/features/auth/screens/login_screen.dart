/// ORCA Financing - Login Screen
library orca_frontend.features.auth.screens.login_screen;

import 'package:flutter/material.dart';
import 'package:orca_frontend/core/constants/app_constants.dart';
import 'package:orca_frontend/core/localization/language_notifier.dart';
import 'package:orca_frontend/core/network/api_client.dart';
import 'package:orca_frontend/core/utils/helpers.dart';
import 'package:orca_frontend/features/auth/controllers/auth_controller.dart';
import 'package:orca_frontend/features/auth/services/auth_repository.dart';
import 'package:orca_frontend/features/auth/screens/register_screen.dart';
import 'package:orca_frontend/features/dashboard/screens/customer_home.dart';
import 'package:orca_frontend/shared/services/api_service.dart';
import 'package:orca_frontend/shared/services/session_service.dart';
import 'package:orca_frontend/shared/widgets/orca_card.dart';
import 'package:orca_frontend/shared/widgets/orca_logo.dart';
import 'package:orca_frontend/shared/widgets/primary_button.dart';
import 'package:orca_frontend/shared/widgets/section_title.dart';

/// Login screen.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final phoneController = TextEditingController();
  final passwordController = TextEditingController();

  bool loading = false;
  bool obscure = true;

  late final AuthController _auth;

  @override
  void initState() {
    super.initState();
    final authRepo = AuthRepository(
      apiService: ApiServiceProvider.of(context),
      sessionService: SessionServiceProvider.of(context),
    );
    _auth = AuthController(
      restoreSessionUseCase: RestoreSessionUseCase(authRepository: authRepo),
      loginUseCase: LoginUseCase(authRepository: authRepo),
      registerUseCase: RegisterUseCase(authRepository: authRepo),
      logoutUseCase: LogoutUseCase(authRepository: authRepo),
    );
  }

  Future<void> submit() async {
    if (phoneController.text.trim().isEmpty ||
        passwordController.text.isEmpty) {
      showMessage(
        context,
        tr('Jaza namba ya simu na nenosiri.',
            'Enter your phone number and password.'),
      );
      return;
    }

    setState(() => loading = true);

    try {
      final success = await _auth.login(
        phoneController.text,
        passwordController.text,
      );

      if (!mounted) return;

      if (success) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const CustomerHome()),
        );
      }
    } catch (e) {
      if (mounted) showMessage(context, readableError(e));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  void dispose() {
    phoneController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(25),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Center(child: OrcaLogo(size: 76)),
                  const SizedBox(height: 25),
                  const Center(
                    child: Text(
                      'ORCA FINANCING',
                      style: TextStyle(
                        color: orcaRed,
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 2,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Center(
                    child: Text(
                      tr('Mikopo ya kompyuta kwa urahisi.',
                          'PC financing made simple.'),
                      style: TextStyle(color: orcaMuted),
                    ),
                  ),
                  const SizedBox(height: 45),
                  SectionTitle(
                    tr('Karibu tena', 'Welcome back'),
                    subtitle: tr(
                      'Ingia kwenye akaunti yako ya ORCA.',
                      'Sign in to your ORCA account.',
                    ),
                  ),
                  const SizedBox(height: 25),
                  TextField(
                    controller: phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      labelText: tr('Namba ya simu', 'Phone number'),
                      prefixIcon: Icon(Icons.phone_outlined),
                      hintText: '+255...',
                    ),
                  ),
                  const SizedBox(height: 15),
                  TextField(
                    controller: passwordController,
                    obscureText: obscure,
                    decoration: InputDecoration(
                      labelText: tr('Nenosiri', 'Password'),
                      prefixIcon: const Icon(Icons.lock_outline),
                      suffixIcon: IconButton(
                        onPressed: () => setState(() => obscure = !obscure),
                        icon: Icon(
                          obscure ? Icons.visibility : Icons.visibility_off,
                        ),
                      ),
                    ),
                    onSubmitted: (_) => submit(),
                  ),
                  const SizedBox(height: 25),
                  PrimaryButton(
                    label: tr('INGIA', 'LOGIN'),
                    icon: Icons.login,
                    loading: loading,
                    onPressed: submit,
                  ),
                  const SizedBox(height: 20),
                  Center(
                    child: TextButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const RegisterScreen(),
                          ),
                        );
                      },
                      child: Text(
                        tr('Huna akaunti? Jisajili',
                            "Don't have an account? Register"),
                        style: TextStyle(color: orcaRed),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Provides ApiService from context (simplified provider pattern)
class ApiServiceProvider {
  static ApiService of(BuildContext context) {
    // In production, use Provider/Riverpod/GetIt. Here we create a new instance.
    return ApiService(
      client: ApiClient(token: null, onUnauthorized: () {}),
      session: SessionService(),
    );
  }
}

class SessionServiceProvider {
  static SessionService of(BuildContext context) {
    return SessionService();
  }
}
