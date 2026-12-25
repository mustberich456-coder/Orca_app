/// ORCA Financing - Register Screen
library orca_frontend.features.auth.screens.register_screen;

import 'package:flutter/material.dart';
import 'package:orca_frontend/core/constants/app_constants.dart';
import 'package:orca_frontend/core/localization/language_notifier.dart';
import 'package:orca_frontend/core/network/api_client.dart';
import 'package:orca_frontend/core/utils/helpers.dart';
import 'package:orca_frontend/features/auth/controllers/auth_controller.dart';
import 'package:orca_frontend/features/auth/services/auth_repository.dart';
import 'package:orca_frontend/shared/services/api_service.dart';
import 'package:orca_frontend/shared/services/session_service.dart';
import 'package:orca_frontend/shared/widgets/orca_card.dart';
import 'package:orca_frontend/shared/widgets/orca_logo.dart';
import 'package:orca_frontend/shared/widgets/primary_button.dart';
import 'package:orca_frontend/shared/widgets/section_title.dart';

/// Register screen.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final nameController = TextEditingController();
  final phoneController = TextEditingController();
  final emailController = TextEditingController();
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
    if (nameController.text.trim().isEmpty ||
        phoneController.text.trim().isEmpty ||
        passwordController.text.length < 8) {
      showMessage(
        context,
        tr(
          'Jaza taarifa zote. Nenosiri liwe na angalau herufi 8.',
          'Complete all fields. Password must be at least 8 characters.',
        ),
      );
      return;
    }

    setState(() => loading = true);

    try {
      final success = await _auth.register(
        fullName: nameController.text,
        phone: phoneController.text,
        email: emailController.text,
        password: passwordController.text,
      );

      if (!mounted) return;

      if (success) {
        showMessage(
          context,
          tr('Akaunti imetengenezwa. Ingia sasa.',
              'Account created. Sign in now.'),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) showMessage(context, readableError(e));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    phoneController.dispose();
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr('Tengeneza akaunti', 'Create account'))),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(22),
          children: [
            const OrcaLogo(size: 60),
            const SizedBox(height: 25),
            SectionTitle(
              tr('Jiunge na ORCA', 'Join ORCA'),
              subtitle: tr(
                'Tengeneza akaunti yako ya mteja.',
                'Create your customer account.',
              ),
            ),
            const SizedBox(height: 22),
            TextField(
              controller: nameController,
              decoration: InputDecoration(
                labelText: tr('Jina kamili', 'Full name'),
                prefixIcon: Icon(Icons.person_outline),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: phoneController,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: tr('Namba ya simu', 'Phone number'),
                prefixIcon: Icon(Icons.phone_outlined),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(
                labelText: tr('Barua pepe (si lazima)', 'Email (optional)'),
                prefixIcon: Icon(Icons.email_outlined),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: passwordController,
              obscureText: obscure,
              decoration: InputDecoration(
                labelText: tr(
                  'Nenosiri (angalau herufi 8)',
                  'Password (minimum 8 characters)',
                ),
                prefixIcon: const Icon(Icons.lock_outline),
                suffixIcon: IconButton(
                  onPressed: () => setState(() => obscure = !obscure),
                  icon: Icon(
                    obscure ? Icons.visibility : Icons.visibility_off,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 25),
            PrimaryButton(
              label: tr('TENGENEZA AKAUNTI', 'CREATE ACCOUNT'),
              loading: loading,
              onPressed: submit,
            ),
          ],
        ),
      ),
    );
  }
}
