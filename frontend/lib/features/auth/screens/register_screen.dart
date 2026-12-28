/// ORCA Financing - Register Screen
library orca_frontend.features.auth.screens.register_screen;

import 'package:material_ui/material_ui.dart';
import 'package:orca_frontend/core/constants/app_constants.dart';
import 'package:orca_frontend/core/localization/language_notifier.dart';
import 'package:orca_frontend/core/localization/language_scope.dart';
import 'package:orca_frontend/core/network/api_client.dart';
import 'package:orca_frontend/core/utils/helpers.dart';
import 'package:orca_frontend/features/auth/controllers/auth_controller.dart';
import 'package:orca_frontend/features/auth/services/auth_repository.dart';
import 'package:orca_frontend/shared/services/api_service.dart';
import 'package:orca_frontend/shared/services/session_service.dart';
import 'package:orca_frontend/shared/widgets/orca_logo.dart';
import 'package:orca_frontend/shared/widgets/primary_button.dart';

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
      apiService: ApiService(
        client: ApiClient(token: null, onUnauthorized: () {}),
        session: SessionService(),
      ),
      sessionService: SessionService(),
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
                'Account created. Sign in now.'));
        Navigator.pop(context);
      } else {
        showMessage(
            context,
            _auth.error ??
                tr('Usajili umeshindikana.', 'Registration failed.'));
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

  Widget _fieldLabel(String text) => Text(
        text,
        style: TextStyle(
          color: orcaMutedLight,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      );

  @override
  Widget build(BuildContext context) {
    watchAppLanguage(context);
    return Scaffold(
      backgroundColor: orcaBlack,
      appBar: AppBar(
        backgroundColor: orcaBlack,
        foregroundColor: orcaText,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          tr('Tengeneza akaunti', 'Create account'),
          style: TextStyle(color: orcaText, fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
          children: [
            Text(
              tr('Jiunge na ORCA', 'Join ORCA'),
              style: TextStyle(
                color: orcaText,
                fontSize: 24,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              tr('Tengeneza akaunti yako ya ORCA Financing.',
                  'Create your ORCA Financing account.'),
              style: TextStyle(color: orcaMuted, fontSize: 13),
            ),
            const SizedBox(height: 32),
            _fieldLabel(tr('Jina kamili', 'Full name')),
            const SizedBox(height: 8),
            TextField(
              controller: nameController,
              style: TextStyle(color: orcaText),
              decoration: InputDecoration(
                hintText: tr('Jina lako kamili', 'Your full name'),
                prefixIcon: Icon(Icons.person_outline, color: orcaMuted),
              ),
            ),
            const SizedBox(height: 18),
            _fieldLabel(tr('Namba ya simu', 'Phone number')),
            const SizedBox(height: 8),
            TextField(
              controller: phoneController,
              keyboardType: TextInputType.phone,
              style: TextStyle(color: orcaText),
              decoration: InputDecoration(
                hintText: '+255...',
                prefixIcon: Icon(Icons.phone_outlined, color: orcaMuted),
              ),
            ),
            const SizedBox(height: 18),
            _fieldLabel(tr('Barua pepe (si lazima)', 'Email (optional)')),
            const SizedBox(height: 8),
            TextField(
              controller: emailController,
              keyboardType: TextInputType.emailAddress,
              style: TextStyle(color: orcaText),
              decoration: InputDecoration(
                hintText: 'you@example.com',
                prefixIcon: Icon(Icons.email_outlined, color: orcaMuted),
              ),
            ),
            const SizedBox(height: 18),
            _fieldLabel(tr('Nenosiri (angalau 8)', 'Password (min 8 chars)')),
            const SizedBox(height: 8),
            TextField(
              controller: passwordController,
              obscureText: obscure,
              style: TextStyle(color: orcaText),
              decoration: InputDecoration(
                hintText: '••••••••',
                prefixIcon: Icon(Icons.lock_outline, color: orcaMuted),
                suffixIcon: IconButton(
                  onPressed: () => setState(() => obscure = !obscure),
                  icon: Icon(
                    obscure
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    color: orcaMuted,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 32),
            PrimaryButton(
              label: tr('TENGENEZA AKAUNTI', 'CREATE ACCOUNT'),
              icon: Icons.person_add_rounded,
              loading: loading,
              onPressed: submit,
            ),
            const SizedBox(height: 20),
            Center(
              child: TextButton(
                onPressed: () => Navigator.pop(context),
                child: RichText(
                  text: TextSpan(
                    text:
                        tr('Una akaunti tayari? ', 'Already have an account? '),
                    style: TextStyle(color: orcaMuted, fontSize: 14),
                    children: [
                      TextSpan(
                        text: tr('Ingia', 'Sign in'),
                        style: const TextStyle(
                          color: orcaRed,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
