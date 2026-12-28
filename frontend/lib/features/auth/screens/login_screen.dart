/// ORCA Financing - Login Screen
library orca_frontend.features.auth.screens.login_screen;

import 'package:material_ui/material_ui.dart';
import 'package:orca_frontend/core/constants/app_constants.dart';
import 'package:orca_frontend/core/localization/language_notifier.dart';
import 'package:orca_frontend/core/localization/language_scope.dart';
import 'package:orca_frontend/core/network/api_client.dart';
import 'package:orca_frontend/core/utils/helpers.dart';
import 'package:orca_frontend/features/auth/controllers/auth_controller.dart';
import 'package:orca_frontend/features/auth/services/auth_repository.dart';
import 'package:orca_frontend/features/auth/screens/register_screen.dart';
import 'package:orca_frontend/features/dashboard/screens/admin_home.dart';
import 'package:orca_frontend/features/dashboard/screens/customer_home.dart';
import 'package:orca_frontend/shared/services/api_service.dart';
import 'package:orca_frontend/shared/services/session_service.dart';
import 'package:orca_frontend/shared/widgets/orca_logo.dart';
import 'package:orca_frontend/shared/widgets/primary_button.dart';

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
              'Enter your phone number and password.'));
      return;
    }
    setState(() => loading = true);
    try {
      final success =
          await _auth.login(phoneController.text, passwordController.text);
      if (!mounted) return;
      if (success) {
        final role = _auth.session?.user?['role']?.toString();
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => role == 'admin' || role == 'super_admin'
                ? const AdminHome()
                : const CustomerHome(),
          ),
        );
      } else {
        showMessage(
            context, _auth.error ?? 'Login imeshindikana. Jaribu tena.');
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
    watchAppLanguage(context);
    return Scaffold(
      backgroundColor: orcaBlack,
      body: Stack(
        children: [
          // ── Decorative background circles ──────────────────────────────
          Positioned(
            top: -80,
            right: -60,
            child: _glowCircle(200, orcaRed.withValues(alpha: 0.08)),
          ),
          Positioned(
            top: 60,
            right: 20,
            child: _glowCircle(120, orcaGradEnd.withValues(alpha: 0.06)),
          ),
          Positioned(
            bottom: -100,
            left: -80,
            child: _glowCircle(260, orcaRed.withValues(alpha: 0.05)),
          ),

          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding:
                    const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ── Logo / Brand ─────────────────────────────────
                      Center(
                        child: Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            color: orcaCard,
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: kDarkBorder, width: 0.8),
                            boxShadow: [
                              BoxShadow(
                                color: orcaRed.withValues(alpha: 0.25),
                                blurRadius: 24,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          padding: const EdgeInsets.all(14),
                          child: const OrcaLogo(size: 52),
                        ),
                      ),
                      const SizedBox(height: 28),
                      Center(
                        child: Column(
                          children: [
                            Text(
                              'ORCA',
                              style: TextStyle(
                                color: orcaText,
                                fontSize: 28,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 4,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              tr('Mikopo ya kompyuta kwa urahisi.',
                                  'PC financing made simple.'),
                              style: TextStyle(
                                color: orcaMuted,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 48),

                      // ── Welcome text ─────────────────────────────────
                      Text(
                        tr('Karibu tena', 'Welcome back'),
                        style: TextStyle(
                          color: orcaText,
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        tr('Ingia kwenye akaunti yako ya ORCA.',
                            'Sign in to your ORCA account.'),
                        style: TextStyle(color: orcaMuted, fontSize: 14),
                      ),
                      const SizedBox(height: 32),

                      // ── Phone Field ──────────────────────────────────
                      _fieldLabel(tr('Namba ya simu', 'Phone number')),
                      const SizedBox(height: 8),
                      TextField(
                        controller: phoneController,
                        keyboardType: TextInputType.phone,
                        style: TextStyle(color: orcaText),
                        decoration: InputDecoration(
                          hintText: '+255...',
                          prefixIcon:
                              Icon(Icons.phone_outlined, color: orcaMuted),
                        ),
                      ),
                      const SizedBox(height: 18),

                      // ── Password Field ───────────────────────────────
                      _fieldLabel(tr('Nenosiri', 'Password')),
                      const SizedBox(height: 8),
                      TextField(
                        controller: passwordController,
                        obscureText: obscure,
                        style: TextStyle(color: orcaText),
                        decoration: InputDecoration(
                          hintText: '••••••••',
                          prefixIcon:
                              Icon(Icons.lock_outline, color: orcaMuted),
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
                        onSubmitted: (_) => submit(),
                      ),
                      const SizedBox(height: 32),

                      // ── Login Button ─────────────────────────────────
                      PrimaryButton(
                        label: tr('INGIA', 'SIGN IN'),
                        icon: Icons.arrow_forward_rounded,
                        loading: loading,
                        onPressed: submit,
                      ),
                      const SizedBox(height: 20),

                      Center(
                        child: TextButton(
                          onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => const RegisterScreen())),
                          child: RichText(
                            text: TextSpan(
                              text: tr(
                                  "Huna akaunti? ", "Don't have an account? "),
                              style: TextStyle(color: orcaMuted, fontSize: 14),
                              children: [
                                TextSpan(
                                  text: tr('Jisajili', 'Register'),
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
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _fieldLabel(String text) => Text(
        text,
        style: TextStyle(
          color: orcaMutedLight,
          fontSize: 13,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.3,
        ),
      );

  Widget _glowCircle(double size, Color color) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color,
        ),
      );
}

class ApiServiceProvider {
  static ApiService of(BuildContext context) => ApiService(
        client: ApiClient(token: null, onUnauthorized: () {}),
        session: SessionService(),
      );
}

class SessionServiceProvider {
  static SessionService of(BuildContext context) => SessionService();
}
