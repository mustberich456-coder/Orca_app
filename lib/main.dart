import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

// ============================================================
// ORCA FINANCING - API CONFIGURATION
// ============================================================

const String apiBase = String.fromEnvironment(
  'API_URL',
  defaultValue: 'https://orca.floatlink.online/api',
);

const Color orcaBlack = Color(0xFF080A0D);
const Color orcaSurface = Color(0xFF12161C);
const Color orcaCard = Color(0xFF191F27);
const Color orcaRed = Color.fromARGB(255, 240, 29, 36);
const Color orcaText = Color(0xFFF2F5F8);
const Color orcaMuted = Color.fromARGB(255, 130, 141, 155);

final ValueNotifier<ThemeMode> appThemeMode = ValueNotifier(ThemeMode.dark);
final ValueNotifier<String> appLanguage = ValueNotifier('sw');

class AppLanguageScope extends InheritedNotifier<ValueNotifier<String>> {
  const AppLanguageScope({
    super.key,
    required ValueNotifier<String> language,
    required super.child,
  }) : super(notifier: language);
}

void watchAppLanguage(BuildContext context) {
  context.dependOnInheritedWidgetOfExactType<AppLanguageScope>();
}

String tr(String swahili, String english) =>
    appLanguage.value == 'sw' ? swahili : english;

Future<void> updateThemeMode(ThemeMode mode) async {
  final preferences = await SharedPreferences.getInstance();
  await preferences.setBool('orca_dark_mode', mode == ThemeMode.dark);
  appThemeMode.value = mode;
}

Future<void> updateLanguage(String language) async {
  final preferences = await SharedPreferences.getInstance();
  await preferences.setString('orca_language', language);
  appLanguage.value = language;
}

// ============================================================
// HELPERS
// ============================================================

Map<String, dynamic> toMap(dynamic value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) {
    return value.map((key, value) => MapEntry(key.toString(), value));
  }
  return {};
}

List<dynamic> toList(dynamic value) {
  return value is List ? value : [];
}

double asNum(dynamic value) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? 0;
}

String money(dynamic value) {
  final amount = asNum(value);
  return 'TZS ${amount.toStringAsFixed(0).replaceAllMapped(
        RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
        (match) => '${match[1]},',
      )}';
}

String readableError(dynamic error) {
  return error.toString().replaceFirst('Exception: ', '');
}

String formatDate(dynamic value) {
  if (value == null) return '-';
  try {
    final date = DateTime.parse(value.toString()).toLocal();
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  } catch (_) {
    return value.toString();
  }
}

// ============================================================
// API SERVICE
// ============================================================

class Api {
  static String? token;
  static Map<String, dynamic>? user;

  static Map<String, String> get headers => {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };

  static Future<dynamic> request(
    String method,
    String path, {
    Map<String, dynamic>? body,
  }) async {
    final uri = Uri.parse('$apiBase$path');

    late http.Response response;

    switch (method.toUpperCase()) {
      case 'POST':
        response = await http.post(
          uri,
          headers: headers,
          body: jsonEncode(body ?? {}),
        );
        break;

      case 'PATCH':
        response = await http.patch(
          uri,
          headers: headers,
          body: jsonEncode(body ?? {}),
        );
        break;

      case 'PUT':
        response = await http.put(
          uri,
          headers: headers,
          body: jsonEncode(body ?? {}),
        );
        break;

      case 'DELETE':
        response = await http.delete(uri, headers: headers);
        break;

      default:
        response = await http.get(uri, headers: headers);
    }

    dynamic data;
    try {
      data = jsonDecode(response.body);
    } catch (_) {
      data = {'message': response.body};
    }

    if (response.statusCode == 401) {
      await logout();
      throw Exception(
        tr(
          'Kipindi chako kimeisha. Tafadhali ingia tena.',
          'Your session expired. Please sign in again.',
        ),
      );
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final map = toMap(data);
      throw Exception(
        map['error'] ??
            map['message'] ??
            tr(
              'Ombi limeshindikana (${response.statusCode})',
              'Request failed (${response.statusCode})',
            ),
      );
    }

    return data;
  }

  static Future<void> restoreSession() async {
    final prefs = await SharedPreferences.getInstance();

    token = prefs.getString('orca_token');

    final savedUser = prefs.getString('orca_user');

    if (savedUser != null) {
      try {
        user = toMap(jsonDecode(savedUser));
      } catch (_) {
        user = null;
      }
    }

    if (token == null || user == null) {
      token = null;
      user = null;
    }
  }

  static Future<void> saveSession(
    String newToken,
    Map<String, dynamic> newUser,
  ) async {
    token = newToken;
    user = newUser;

    final prefs = await SharedPreferences.getInstance();

    await prefs.setString('orca_token', newToken);
    await prefs.setString('orca_user', jsonEncode(newUser));
  }

  static Future<void> logout() async {
    token = null;
    user = null;

    final prefs = await SharedPreferences.getInstance();

    await prefs.remove('orca_token');
    await prefs.remove('orca_user');
  }

  // AUTH

  static Future<void> login(String phone, String password) async {
    final data = toMap(await request(
      'POST',
      '/auth/login',
      body: {
        'phone': phone.trim(),
        'password': password,
      },
    ));

    final newToken = data['token']?.toString();

    if (newToken == null || newToken.isEmpty) {
      throw Exception(
        tr('Seva haikurudisha tokeni.', 'The server did not return a token.'),
      );
    }

    await saveSession(newToken, toMap(data['user']));
  }

  static Future<void> register({
    required String fullName,
    required String phone,
    required String email,
    required String password,
  }) async {
    await request(
      'POST',
      '/auth/register',
      body: {
        'full_name': fullName.trim(),
        'phone': phone.trim(),
        'email': email.trim().isEmpty ? null : email.trim(),
        'password': password,
      },
    );
  }

  // CUSTOMER

  static Future<List<dynamic>> devices() async {
    return toList(await request('GET', '/devices'));
  }

  static Future<List<dynamic>> loans() async {
    return toList(await request('GET', '/loans'));
  }

  static Future<List<dynamic>> payments() async {
    return toList(await request('GET', '/payments/history'));
  }

  static Future<dynamic> requestPayment(
    int loanId,
    double amount,
  ) async {
    return await request(
      'POST',
      '/payments/request',
      body: {
        'loan_id': loanId,
        'amount': amount,
      },
    );
  }

  // ADMIN

  static Future<Map<String, dynamic>> adminSummary() async {
    return toMap(await request('GET', '/admin/summary'));
  }

  static Future<List<dynamic>> adminUsers(
      {int limit = 10, int offset = 0}) async {
    final result =
        await request('GET', '/admin/users?limit=$limit&offset=$offset');
    final map = toMap(result);
    return toList(map['users'] ?? result);
  }

  static Future<Map<String, dynamic>> adminIdentityDocument(
    String userId, {
    bool reveal = false,
  }) async {
    if (userId.trim().isEmpty) {
      throw ArgumentError('A valid user ID is required.');
    }

    final query = reveal ? '?reveal=true' : '';
    final result = await request(
      'GET',
      '/admin/users/${Uri.encodeComponent(userId)}/identity$query',
    );

    return toMap(result);
  }

  static Future<List<dynamic>> adminDevices() async {
    final result = await request('GET', '/admin/devices');
    final map = toMap(result);
    return toList(map['devices'] ?? result);
  }

  static Future<List<dynamic>> adminPayments() async {
    final result = await request('GET', '/admin/payments');
    final map = toMap(result);
    return toList(map['payments'] ?? map['transactions'] ?? result);
  }

  static Future<void> setAdminUserRole(String userId, String role) async {
    if (userId.isEmpty || !['admin', 'customer'].contains(role)) {
      throw ArgumentError(
        tr(
          'Kitambulisho cha mtumiaji na jukumu sahihi vinahitajika.',
          'A valid user ID and role are required.',
        ),
      );
    }
    await request(
      'PATCH',
      '/admin/users/${Uri.encodeComponent(userId)}',
      body: {'role': role},
    );
  }

  static Future<void> deleteAdminUser(String userId) async {
    if (userId.isEmpty) {
      throw ArgumentError(
        tr('Kitambulisho cha mtumiaji kinahitajika.', 'A user ID is required.'),
      );
    }
    await request('DELETE', '/admin/users/${Uri.encodeComponent(userId)}');
  }

  static Future<void> deleteAdminDevice(String deviceId) async {
    if (deviceId.isEmpty) {
      throw ArgumentError(
        tr('Kitambulisho cha kifaa kinahitajika.', 'A device ID is required.'),
      );
    }
    await request('DELETE', '/admin/devices/${Uri.encodeComponent(deviceId)}');
  }

  static Future<dynamic> registerPC({
    required String phone,
    required String deviceLabel,
    required String platform,
    required String identityType,
    required String identityNumber,
    required double principal,
    required double deposit,
    required double installment,
  }) async {
    return await request(
      'POST',
      '/admin/devices',
      body: {
        'phone': phone.trim(),
        'device_label': deviceLabel.trim(),
        'platform': platform,
        'identity_type': identityType,
        'identity_number': identityNumber.trim(),
        'principal_amount': principal,
        'deposit_amount': deposit,
        'installment_amount': installment,
      },
    );
  }
}

// ============================================================
// APPLICATION ENTRY
// ============================================================

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Api.restoreSession();
  final preferences = await SharedPreferences.getInstance();
  appThemeMode.value = preferences.getBool('orca_dark_mode') ?? true
      ? ThemeMode.dark
      : ThemeMode.light;
  appLanguage.value = preferences.getString('orca_language') ?? 'sw';

  runApp(const OrcaApp());
}

class OrcaApp extends StatelessWidget {
  const OrcaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: appThemeMode,
      builder: (context, themeMode, _) => MaterialApp(
        title: 'ORCA Financing',
        debugShowCheckedModeBanner: false,
        themeMode: themeMode,
        builder: (context, child) => AppLanguageScope(
          language: appLanguage,
          child: child ?? const SizedBox.shrink(),
        ),
        theme: _buildTheme(Brightness.light),
        darkTheme: _buildTheme(Brightness.dark),
        home: Api.token == null || Api.user == null
            ? const LoginScreen()
            : const MainShell(),
      ),
    );
  }

  ThemeData _buildTheme(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final background = isDark ? orcaBlack : const Color(0xFFF6F7F9);
    final surface = isDark ? orcaSurface : Colors.white;
    final inputFill = isDark ? orcaCard : const Color(0xFFF0F2F5);
    final border = isDark ? const Color(0xFF252D37) : const Color(0xFFDCE1E7);

    return ThemeData(
      brightness: brightness,
      scaffoldBackgroundColor: background,
      primaryColor: orcaRed,
      colorScheme: ColorScheme(
        brightness: brightness,
        primary: orcaRed,
        onPrimary: Colors.white,
        secondary: orcaRed,
        onSecondary: Colors.white,
        error: const Color(0xFFFF6464),
        onError: Colors.white,
        surface: surface,
        onSurface: isDark ? orcaText : const Color(0xFF171A1F),
      ),
      useMaterial3: true,
      fontFamily: 'Roboto',
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: isDark ? orcaText : const Color(0xFF171A1F),
        elevation: 0,
        centerTitle: false,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: inputFill,
        hintStyle: const TextStyle(color: orcaMuted),
        labelStyle: const TextStyle(color: orcaMuted),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: orcaRed),
        ),
      ),
    );
  }
}

// ============================================================
// SHARED WIDGETS
// ============================================================

class ThemeModeButton extends StatelessWidget {
  const ThemeModeButton({super.key});

  @override
  Widget build(BuildContext context) {
    watchAppLanguage(context);
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: appThemeMode,
      builder: (context, mode, _) => IconButton(
        tooltip: mode == ThemeMode.dark
            ? tr('Badilisha kwenda mwanga', 'Switch to light')
            : tr('Badilisha kwenda giza', 'Switch to dark'),
        onPressed: () => updateThemeMode(
          mode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark,
        ),
        visualDensity: VisualDensity.compact,
        icon: Icon(
          mode == ThemeMode.dark ? Icons.light_mode_outlined : Icons.dark_mode,
        ),
      ),
    );
  }
}

class LanguageMenuButton extends StatelessWidget {
  const LanguageMenuButton({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: appLanguage,
      builder: (context, language, _) => PopupMenuButton<String>(
        tooltip: tr('Lugha', 'Language'),
        initialValue: language,
        onSelected: updateLanguage,
        itemBuilder: (context) => const [
          PopupMenuItem(value: 'sw', child: Text('Kiswahili')),
          PopupMenuItem(value: 'en', child: Text('English')),
        ],
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Center(
            child: Text(
              language.toUpperCase(),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ),
      ),
    );
  }
}

class OrcaLogo extends StatelessWidget {
  final double size;
  const OrcaLogo({super.key, this.size = 48});
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Image.asset('assets/images/orca-logo-w.png', fit: BoxFit.contain,
          errorBuilder: (context, error, stackTrace) {
        return Icon(
          Icons.image_not_supported_outlined,
          color: orcaRed,
          size: size * 0.9,
        );
      }),
    );
  }
}

class OrcaCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;

  const OrcaCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Theme.of(context).brightness == Brightness.dark
              ? const Color(0xFF252D37)
              : const Color(0xFFE5E8EC),
        ),
      ),
      child: child,
    );
  }
}

class PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final IconData? icon;

  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      width: double.infinity,
      child: ElevatedButton(
        onPressed: loading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: orcaRed,
          foregroundColor: orcaBlack,
          disabledBackgroundColor: orcaRed.withValues(alpha: 0.4),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: loading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: orcaBlack,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[
                    Icon(icon),
                    const SizedBox(width: 8),
                  ],
                  Text(
                    label,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String title;
  final String? subtitle;

  const SectionTitle(this.title, {super.key, this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.bold,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 5),
          Text(
            subtitle!,
            style: const TextStyle(color: orcaMuted, fontSize: 13),
          ),
        ],
      ],
    );
  }
}

class StatusPill extends StatelessWidget {
  final String status;

  const StatusPill(this.status, {super.key});

  @override
  Widget build(BuildContext context) {
    watchAppLanguage(context);
    final normalized = status.toLowerCase();

    final Color color = normalized == 'paid' ||
            normalized == 'confirmed' ||
            normalized == 'active'
        ? orcaRed
        : normalized == 'pending'
            ? Colors.orangeAccent
            : Colors.redAccent;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Text(
        switch (normalized) {
          'active' => tr('INAENDELEA', 'ACTIVE'),
          'paid' => tr('IMELIPWA', 'PAID'),
          'confirmed' => tr('IMETHIBITISHWA', 'CONFIRMED'),
          'pending' => tr('INASUBIRI', 'PENDING'),
          'failed' => tr('IMESHINDWA', 'FAILED'),
          'rejected' => tr('IMEKATALIWA', 'REJECTED'),
          'admin' => tr('MSIMAMIZI', 'ADMIN'),
          'customer' => tr('MTUMIAJI', 'CUSTOMER'),
          'super_admin' => tr('MSIMAMIZI MKUU', 'SUPER ADMIN'),
          _ => status.toUpperCase(),
        },
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

class _ProfileAvatar extends StatelessWidget {
  final String url;
  final String initial;

  const _ProfileAvatar({required this.url, required this.initial});

  @override
  Widget build(BuildContext context) {
    final uri = Uri.tryParse(url);
    final validUrl = uri != null &&
        ['http', 'https'].contains(uri.scheme) &&
        uri.host.isNotEmpty;

    Widget fallback() => Center(
          child: Text(
            initial,
            style: const TextStyle(
              color: orcaBlack,
              fontSize: 32,
              fontWeight: FontWeight.bold,
            ),
          ),
        );

    return CircleAvatar(
      radius: 43,
      backgroundColor: orcaRed,
      child: ClipOval(
        child: SizedBox(
          width: 86,
          height: 86,
          child: !validUrl
              ? fallback()
              : Image.network(
                  url,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => fallback(),
                ),
        ),
      ),
    );
  }
}

void showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(message),
      backgroundColor: orcaCard,
    ),
  );
}

// ============================================================
// LOGIN SCREEN
// ============================================================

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
      await Api.login(
        phoneController.text,
        passwordController.text,
      );

      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const MainShell()),
      );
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

// ============================================================
// REGISTER SCREEN
// ============================================================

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
      await Api.register(
        fullName: nameController.text,
        phone: phoneController.text,
        email: emailController.text,
        password: passwordController.text,
      );

      if (!mounted) return;

      showMessage(
        context,
        tr('Akaunti imetengenezwa. Ingia sasa.',
            'Account created. Sign in now.'),
      );

      Navigator.pop(context);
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
    watchAppLanguage(context);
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

// ============================================================
// MAIN NAVIGATION
// ============================================================

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int selectedIndex = 0;

  bool get isAdmin {
    final role = Api.user?['role']?.toString();
    return role == 'admin' || role == 'super_admin';
  }

  @override
  Widget build(BuildContext context) {
    watchAppLanguage(context);
    final pages = isAdmin
        ? [
            const AdminOverview(),
            const AdminUsersPage(),
            const AdminDevicesPage(),
            const AdminTransactionsPage(),
            const AdminRegisterPC(),
            const ProfileScreen(),
          ]
        : [
            const CustomerHome(),
            const PaymentScreen(),
            const HistoryScreen(),
            const ProfileScreen(),
          ];

    final destinations = isAdmin
        ? [
            NavigationDestination(
                icon: Icon(Icons.dashboard_outlined),
                selectedIcon: Icon(Icons.dashboard),
                label: tr('Dashibodi', 'Dashboard')),
            NavigationDestination(
                icon: Icon(Icons.people_outline),
                selectedIcon: Icon(Icons.people),
                label: tr('Watumiaji', 'Users')),
            NavigationDestination(
                icon: Icon(Icons.devices_outlined),
                selectedIcon: Icon(Icons.devices),
                label: tr('Vifaa', 'Devices')),
            NavigationDestination(
                icon: Icon(Icons.receipt_long_outlined),
                selectedIcon: Icon(Icons.receipt_long),
                label: tr('Miamala', 'Transactions')),
          ]
        : [
            NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home),
                label: tr('Nyumbani', 'Home')),
            NavigationDestination(
                icon: Icon(Icons.payments_outlined),
                selectedIcon: Icon(Icons.payments),
                label: tr('Lipa', 'Pay')),
            NavigationDestination(
                icon: Icon(Icons.history),
                selectedIcon: Icon(Icons.history),
                label: tr('Historia', 'History')),
            NavigationDestination(
                icon: Icon(Icons.person_outline),
                selectedIcon: Icon(Icons.person),
                label: tr('Wasifu', 'Profile')),
          ];

    if (selectedIndex >= pages.length) selectedIndex = 0;
    const adminDestinationPages = [0, 1, 2, 3];
    final navigationIndex = isAdmin
        ? adminDestinationPages.indexOf(selectedIndex).clamp(0, 3)
        : selectedIndex;

    return Scaffold(
      body: isAdmin
          ? Column(
              children: [
                AdminTopBar(
                  selectedIndex: selectedIndex,
                  onNavigate: (index) => setState(() => selectedIndex = index),
                ),
                Expanded(
                  child: IndexedStack(
                    index: selectedIndex,
                    children: pages,
                  ),
                ),
              ],
            )
          : Column(
              children: [
                const CustomerTopBar(),
                Expanded(
                  child: IndexedStack(
                    index: selectedIndex,
                    children: pages,
                  ),
                ),
              ],
            ),
      bottomNavigationBar: NavigationBar(
        backgroundColor: Theme.of(context).colorScheme.surface,
        indicatorColor: orcaRed.withValues(alpha: 0.15),
        selectedIndex: navigationIndex,
        onDestinationSelected: (index) {
          setState(
            () =>
                selectedIndex = isAdmin ? adminDestinationPages[index] : index,
          );
        },
        destinations: destinations,
      ),
    );
  }
}

class AdminTopBar extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onNavigate;

  const AdminTopBar({
    super.key,
    required this.selectedIndex,
    required this.onNavigate,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
        child: Row(
          children: [
            const OrcaLogo(size: 38),
            const SizedBox(width: 8),
            const Expanded(
              child: Text(
                'ORCA ADMIN',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.8,
                ),
              ),
            ),
            ValueListenableBuilder<String>(
              valueListenable: appLanguage,
              builder: (context, language, _) => Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: language == 'sw' ? 'Wasifu' : 'Profile',
                    onPressed: () => onNavigate(5),
                    color: selectedIndex == 5 ? orcaRed : null,
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.person_outline),
                  ),
                  IconButton(
                    tooltip: language == 'sw' ? 'Sajili' : 'Register',
                    onPressed: () => onNavigate(4),
                    color: selectedIndex == 4 ? orcaRed : null,
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.add_box_outlined),
                  ),
                  const LanguageMenuButton(),
                  const ThemeModeButton(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class CustomerTopBar extends StatelessWidget {
  const CustomerTopBar({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Align(
        alignment: Alignment.centerRight,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 4, 12, 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: const [
              LanguageMenuButton(),
              ThemeModeButton(),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// CUSTOMER HOME
// ============================================================

class CustomerHome extends StatefulWidget {
  const CustomerHome({super.key});

  @override
  State<CustomerHome> createState() => _CustomerHomeState();
}

class _CustomerHomeState extends State<CustomerHome> {
  bool loading = true;
  List<dynamic> devices = [];
  List<dynamic> loans = [];

  @override
  void initState() {
    super.initState();
    loadData();
  }

  Future<void> loadData() async {
    setState(() => loading = true);

    try {
      final results = await Future.wait([
        Api.devices(),
        Api.loans(),
      ]);

      if (!mounted) return;

      setState(() {
        devices = results[0];
        loans = results[1];
      });
    } catch (e) {
      if (mounted) showMessage(context, readableError(e));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  double get totalBalance {
    return loans.fold<double>(
      0,
      (sum, item) => sum + asNum(toMap(item)['balance_amount']),
    );
  }

  @override
  Widget build(BuildContext context) {
    watchAppLanguage(context);
    final name = Api.user?['full_name']?.toString() ?? tr('Mteja', 'Customer');

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: loadData,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Row(
              children: [
                const OrcaLogo(size: 44),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'ORCA FINANCING',
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: loadData,
                  icon: const Icon(Icons.refresh, color: orcaRed),
                ),
              ],
            ),
            const SizedBox(height: 28),
            Text(
              tr('Habari, $name', 'Hello, $name'),
              style: const TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              tr(
                'Huu hapa ni muhtasari wa fedha zako.',
                'Here is your financing overview.',
              ),
              style: TextStyle(color: orcaMuted),
            ),
            const SizedBox(height: 24),
            OrcaCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr('JUMLA YA DENI LILILOSALIA', 'TOTAL OUTSTANDING'),
                    style: TextStyle(
                      color: orcaMuted,
                      fontSize: 11,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    money(totalBalance),
                    style: const TextStyle(
                      fontSize: 29,
                      color: orcaRed,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 15),
                  Row(
                    children: [
                      const Icon(
                        Icons.account_balance_wallet_outlined,
                        color: orcaRed,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        tr(
                          'Mikopo ${loans.length}',
                          '${loans.length} loan record(s)',
                        ),
                        style: const TextStyle(color: orcaMuted),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 25),
            SectionTitle(
              tr('Vifaa vyangu', 'My devices'),
              subtitle: tr(
                'Kompyuta zilizosajiliwa kwenye akaunti yako.',
                'PCs registered to your account.',
              ),
            ),
            const SizedBox(height: 14),
            if (loading)
              const Center(child: CircularProgressIndicator())
            else if (devices.isEmpty)
              OrcaCard(
                child: Text(
                  tr(
                    'Bado hakuna kompyuta iliyosajiliwa kwenye akaunti yako.',
                    'No PC is registered to your account yet.',
                  ),
                  style: TextStyle(color: orcaMuted),
                ),
              )
            else
              ...devices.map((item) {
                final device = toMap(item);

                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: OrcaCard(
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: orcaRed.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(13),
                          ),
                          child: const Icon(
                            Icons.laptop_mac,
                            color: orcaRed,
                          ),
                        ),
                        const SizedBox(width: 13),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                device['device_label']?.toString() ?? 'PC',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                device['public_code']?.toString() ?? '-',
                                style: const TextStyle(
                                  color: orcaMuted,
                                  fontSize: 12,
                                ),
                              ),
                              Text(
                                device['platform']?.toString() ?? '-',
                                style: const TextStyle(
                                  color: orcaMuted,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                        StatusPill(
                          device['status']?.toString() ?? 'unknown',
                        ),
                      ],
                    ),
                  ),
                );
              }),
            const SizedBox(height: 22),
            SectionTitle(tr('Mikopo yangu', 'My loans')),
            const SizedBox(height: 14),
            if (!loading && loans.isEmpty)
              OrcaCard(
                child: Text(
                  tr('Hakuna mkopo uliosajiliwa kwa sasa.',
                      'No loans registered yet.'),
                  style: TextStyle(color: orcaMuted),
                ),
              ),
            ...loans.map((item) {
              final loan = toMap(item);

              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: OrcaCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              tr('Mkopo wa kompyuta', 'PC Financing'),
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                          StatusPill(
                            loan['status']?.toString() ?? 'active',
                          ),
                        ],
                      ),
                      const SizedBox(height: 13),
                      Text(
                        money(loan['balance_amount']),
                        style: const TextStyle(
                          color: orcaRed,
                          fontSize: 23,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        tr('Salio lililosalia', 'Remaining balance'),
                        style: TextStyle(color: orcaMuted, fontSize: 12),
                      ),
                      const Divider(height: 25, color: Color(0xFF303944)),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            tr('Kiasi cha awamu', 'Installment'),
                            style: TextStyle(color: orcaMuted),
                          ),
                          Text(money(loan['installment_amount'])),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// CUSTOMER PAYMENT SCREEN
// ============================================================

class PaymentScreen extends StatefulWidget {
  const PaymentScreen({super.key});

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  List<dynamic> loans = [];
  bool loading = true;
  bool submitting = false;

  int? selectedLoan;
  final amountController = TextEditingController();

  @override
  void initState() {
    super.initState();
    loadLoans();
  }

  Future<void> loadLoans() async {
    try {
      final result = await Api.loans();

      if (!mounted) return;

      setState(() {
        loans = result.where((item) {
          return toMap(item)['status'] == 'active';
        }).toList();

        selectedLoan = loans.isNotEmpty
            ? int.tryParse(toMap(loans.first)['id'].toString())
            : null;
      });
    } catch (e) {
      if (mounted) showMessage(context, readableError(e));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> submitPayment() async {
    final amount = double.tryParse(amountController.text.trim());

    if (selectedLoan == null || amount == null || amount <= 0) {
      showMessage(
        context,
        tr('Chagua mkopo na uweke kiasi sahihi.',
            'Select a loan and enter a valid amount.'),
      );
      return;
    }

    final selected = loans.firstWhere(
      (item) => toMap(item)['id'].toString() == selectedLoan.toString(),
      orElse: () => null,
    );

    if (selected == null) return;

    final balance = asNum(toMap(selected)['balance_amount']);

    if (amount > balance) {
      showMessage(
        context,
        tr('Kiasi kimezidi salio la mkopo.',
            'Amount exceeds the loan balance.'),
      );
      return;
    }

    setState(() => submitting = true);

    try {
      final result = toMap(
        await Api.requestPayment(selectedLoan!, amount),
      );

      if (!mounted) return;

      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          backgroundColor: orcaCard,
          title: Text(tr('Ombi la malipo', 'Payment request')),
          content: Text(
            tr(
              'Namba ya kumbukumbu: ${result['reference'] ?? '-'}\n\n'
                  'Hali: ${result['status'] ?? 'pending'}\n\n'
                  'Ombi limehifadhiwa. Huu si uthibitisho wa malipo kukamilika.',
              'Reference: ${result['reference'] ?? '-'}\n\n'
                  'Status: ${result['status'] ?? 'pending'}\n\n'
                  'Request saved. This does not confirm a completed payment.',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(tr('FUNGA', 'CLOSE')),
            ),
          ],
        ),
      );

      amountController.clear();
    } catch (e) {
      if (mounted) showMessage(context, readableError(e));
    } finally {
      if (mounted) setState(() => submitting = false);
    }
  }

  @override
  void dispose() {
    amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    watchAppLanguage(context);
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const OrcaLogo(size: 45),
          const SizedBox(height: 22),
          SectionTitle(
            tr('Lipa', 'Make a payment'),
            subtitle: tr(
              'Chagua mkopo na kiasi unachotaka kulipa.',
              'Select a loan and the amount you want to pay.',
            ),
          ),
          const SizedBox(height: 24),
          if (loading)
            const Center(child: CircularProgressIndicator())
          else if (loans.isEmpty)
            OrcaCard(
              child: Text(
                tr(
                  'Hakuna mkopo unaoweza kulipia kwa sasa.',
                  'There are no active loans available for payment.',
                ),
                style: TextStyle(color: orcaMuted),
              ),
            )
          else ...[
            DropdownButtonFormField<int>(
              initialValue: selectedLoan,
              dropdownColor: orcaCard,
              decoration: InputDecoration(
                labelText: tr('Chagua mkopo', 'Select loan'),
                prefixIcon: Icon(Icons.computer),
              ),
              items: loans.map((item) {
                final loan = toMap(item);
                final id = int.tryParse(loan['id'].toString()) ?? 0;

                return DropdownMenuItem(
                  value: id,
                  child: Text(
                    tr(
                      'Mkopo #$id - ${money(loan['balance_amount'])}',
                      'Loan #$id - ${money(loan['balance_amount'])}',
                    ),
                  ),
                );
              }).toList(),
              onChanged: (value) => setState(() => selectedLoan = value),
            ),
            const SizedBox(height: 18),
            TextField(
              controller: amountController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: tr('Kiasi (TZS)', 'Amount (TZS)'),
                prefixIcon: Icon(Icons.payments_outlined),
                hintText: tr('Weka kiasi', 'Enter amount'),
              ),
            ),
            const SizedBox(height: 22),
            PrimaryButton(
              label: tr('TUMA OMBI LA MALIPO', 'SUBMIT PAYMENT REQUEST'),
              icon: Icons.arrow_forward,
              loading: submitting,
              onPressed: submitPayment,
            ),
            const SizedBox(height: 18),
            OrcaCard(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline, color: Colors.orangeAccent),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      tr(
                        'Ombi la malipo pekee halimaanishi kuwa pesa '
                            'zimepokelewa. Malipo yatathibitishwa baada ya '
                            'uthibitisho wa mtoa huduma.',
                        'A payment request does not mean funds have been '
                            'received. Payment is confirmed after provider '
                            'verification.',
                      ),
                      style: TextStyle(
                        color: orcaMuted,
                        height: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ============================================================
// CUSTOMER PAYMENT HISTORY
// ============================================================

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  List<dynamic> records = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    loadHistory();
  }

  Future<void> loadHistory() async {
    setState(() => loading = true);

    try {
      final result = await Api.payments();

      if (mounted) setState(() => records = result);
    } catch (e) {
      if (mounted) showMessage(context, readableError(e));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    watchAppLanguage(context);
    return SafeArea(
      child: RefreshIndicator(
        onRefresh: loadHistory,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const OrcaLogo(size: 45),
            const SizedBox(height: 22),
            SectionTitle(
              tr('Historia ya malipo', 'Payment history'),
              subtitle: tr(
                'Rekodi za malipo ya akaunti yako.',
                'Payment records for your account.',
              ),
            ),
            const SizedBox(height: 20),
            if (loading)
              const Center(child: CircularProgressIndicator())
            else if (records.isEmpty)
              OrcaCard(
                child: Text(
                  tr('Bado hakuna rekodi za malipo.',
                      'No payment records yet.'),
                  style: TextStyle(color: orcaMuted),
                ),
              )
            else
              ...records.map((item) {
                final record = toMap(item);

                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: OrcaCard(
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(11),
                          decoration: BoxDecoration(
                            color: orcaRed.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.receipt_long,
                            color: orcaRed,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                money(record['amount']),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                record['reference']?.toString() ?? '-',
                                style: const TextStyle(
                                  color: orcaMuted,
                                  fontSize: 11,
                                ),
                              ),
                              Text(
                                formatDate(record['created_at']),
                                style: const TextStyle(
                                  color: orcaMuted,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                        StatusPill(
                          record['status']?.toString() ?? 'pending',
                        ),
                      ],
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// ADMIN OVERVIEW
// ============================================================

class AdminOverview extends StatefulWidget {
  const AdminOverview({super.key});

  @override
  State<AdminOverview> createState() => _AdminOverviewState();
}

class _AdminOverviewState extends State<AdminOverview> {
  Map<String, dynamic> summary = {};
  bool loading = true;

  @override
  void initState() {
    super.initState();
    loadSummary();
  }

  Future<void> loadSummary() async {
    setState(() => loading = true);

    try {
      final result = await Api.adminSummary();

      if (mounted) setState(() => summary = result);
    } catch (e) {
      if (mounted) showMessage(context, readableError(e));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Widget statCard(
    String title,
    dynamic value,
    IconData icon, {
    bool currency = false,
  }) {
    return OrcaCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: orcaRed, size: 23),
          const SizedBox(height: 10),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              currency ? money(value) : (value ?? 0).toString(),
              style: const TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: orcaMuted,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    watchAppLanguage(context);
    final name =
        Api.user?['full_name']?.toString() ?? tr('Msimamizi', 'Administrator');

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: loadSummary,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            AdminSearchBar(
                onSearch: (q) => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => AdminSearchResults(query: q)))),
            const SizedBox(height: 18),
            Text(
              tr('Dashibodi', 'Dashboard'),
              style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              tr('Karibu, $name', 'Welcome, $name'),
              style: const TextStyle(color: orcaMuted),
            ),
            const SizedBox(height: 25),
            if (loading)
              const Center(child: CircularProgressIndicator())
            else ...[
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.35,
                children: [
                  statCard(
                    tr('Watumiaji wote', 'Total users'),
                    summary['users'],
                    Icons.people_outline,
                  ),
                  statCard(
                    tr('Vifaa vilivyosajiliwa', 'Registered devices'),
                    summary['devices'],
                    Icons.devices,
                  ),
                  statCard(
                    tr('Jumla ya mikopo', 'Total loans'),
                    summary['loans'],
                    Icons.account_balance_outlined,
                  ),
                  statCard(
                    tr('Deni lililosalia', 'Outstanding'),
                    summary['outstanding'],
                    Icons.money_off,
                    currency: true,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              OrcaCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr('MALIPO YALIYOTHIBITISHWA', 'CONFIRMED PAYMENTS'),
                      style: TextStyle(
                        color: orcaMuted,
                        letterSpacing: 1,
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      money(summary['confirmed_payments']),
                      style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        color: orcaRed,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 18),
            AdminOverviewCharts(
              users: asNum(summary['users']),
              devices: asNum(summary['devices']),
              loans: asNum(summary['loans']),
              payments: asNum(summary['confirmed_payments']),
              outstanding: asNum(summary['outstanding']),
            ),
            const SizedBox(height: 16),
            const SizedBox(height: 25),
            SectionTitle(tr('Taarifa muhimu', 'Quick information')),
            const SizedBox(height: 12),
            OrcaCard(
              child: Text(
                tr(
                  'Tumia Sajili Kompyuta kuweka mteja, kifaa na taarifa za '
                      'mkopo. Takwimu za dashibodi zinatoka kwenye ORCA API.',
                  'Use Register PC to add a customer, device and loan details. '
                      'Dashboard statistics are provided by the ORCA API.',
                ),
                style: TextStyle(color: orcaMuted, height: 1.6),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ADMIN DIRECTORY / SEARCH / LANGUAGE
class AdminSearchBar extends StatefulWidget {
  final ValueChanged<String> onSearch;
  const AdminSearchBar({super.key, required this.onSearch});
  @override
  State<AdminSearchBar> createState() => _AdminSearchBarState();
}

class _AdminSearchBarState extends State<AdminSearchBar> {
  final c = TextEditingController();
  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    watchAppLanguage(context);
    return TextField(
      controller: c,
      textInputAction: TextInputAction.search,
      onSubmitted: (v) {
        if (v.trim().isNotEmpty) widget.onSearch(v.trim());
      },
      decoration: InputDecoration(
        hintText: tr('Tafuta ORCA...', 'Search ORCA...'),
        prefixIcon: const Icon(Icons.search),
        suffixIcon: IconButton(
          tooltip: tr('Tafuta', 'Search'),
          icon: const Icon(Icons.arrow_forward),
          onPressed: () => widget.onSearch(c.text.trim()),
        ),
      ),
    );
  }
}

Future<bool> _confirmAdminDelete(
  BuildContext context, {
  required String title,
  required String message,
}) async {
  return await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          backgroundColor: orcaCard,
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(tr('GHAIRI', 'CANCEL')),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(tr('FUTA', 'DELETE'),
                  style: TextStyle(color: Colors.redAccent)),
            ),
          ],
        ),
      ) ??
      false;
}

class AdminUsersPage extends StatefulWidget {
  const AdminUsersPage({super.key});

  @override
  State<AdminUsersPage> createState() => _AdminUsersPageState();
}

class _AdminUsersPageState extends State<AdminUsersPage> {
  final List<dynamic> users = [];
  final Set<String> busyUserIds = {};
  final int batchSize = 10;
  bool loading = true;
  bool moreLoading = false;
  bool hasMore = true;
  String filter = '';

  String _userId(Map<String, dynamic> user) =>
      (user['id'] ?? user['user_id'] ?? '').toString();

  String _role(Map<String, dynamic> user) =>
      (user['role'] ?? 'customer').toString().toLowerCase();

  Future<void> load({bool reset = false}) async {
    if (reset) {
      setState(() {
        loading = true;
        users.clear();
      });
    } else {
      setState(() => moreLoading = true);
    }

    try {
      final result = await Api.adminUsers(
        limit: batchSize,
        offset: reset ? 0 : users.length,
      );
      if (mounted) {
        setState(() {
          users.addAll(result);
          hasMore = result.length >= batchSize;
        });
      }
    } catch (error) {
      if (mounted) showMessage(context, readableError(error));
    } finally {
      if (mounted) {
        setState(() {
          loading = false;
          moreLoading = false;
        });
      }
    }
  }

  Future<void> changeRole(Map<String, dynamic> user, String? role) async {
    if (role == null) return;
    final id = _userId(user);
    if (id.isEmpty || busyUserIds.contains(id)) return;

    setState(() => busyUserIds.add(id));
    try {
      await Api.setAdminUserRole(id, role);
      if (!mounted) return;
      setState(() {
        final index = users.indexWhere(
          (item) => _userId(toMap(item)) == id,
        );
        if (index >= 0) {
          users[index] = {...toMap(users[index]), 'role': role};
        }
      });
      showMessage(
        context,
        tr(
          'Jukumu limebadilishwa kuwa ${role == 'admin' ? 'Msimamizi' : 'Mtumiaji'}.',
          'Role updated to ${role == 'admin' ? 'Admin' : 'User'}.',
        ),
      );
    } catch (error) {
      if (mounted) showMessage(context, readableError(error));
    } finally {
      if (mounted) setState(() => busyUserIds.remove(id));
    }
  }

  Future<void> deleteUser(Map<String, dynamic> user) async {
    final id = _userId(user);
    if (id.isEmpty || busyUserIds.contains(id)) return;
    final name = user['full_name']?.toString() ?? 'this user';
    final confirmed = await _confirmAdminDelete(
      context,
      title: tr('Futa $name?', 'Delete $name?'),
      message: tr(
        'Hii itafuta akaunti ya mtumiaji kabisa.',
        'This will permanently delete the user account.',
      ),
    );
    if (!confirmed || !mounted) return;

    setState(() => busyUserIds.add(id));
    try {
      await Api.deleteAdminUser(id);
      if (!mounted) return;
      setState(() => users.removeWhere((item) => _userId(toMap(item)) == id));
      showMessage(context, tr('Mtumiaji amefutwa.', 'User deleted.'));
    } catch (error) {
      if (mounted) showMessage(context, readableError(error));
    } finally {
      if (mounted) setState(() => busyUserIds.remove(id));
    }
  }

  @override
  void initState() {
    super.initState();
    load(reset: true);
  }

  @override
  Widget build(BuildContext context) {
    watchAppLanguage(context);
    final currentUserId = Api.user?['id']?.toString();
    final filtered = users
        .where(
          (user) => toMap(user)
              .values
              .join(' ')
              .toLowerCase()
              .contains(filter.toLowerCase()),
        )
        .toList();

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: () => load(reset: true),
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            AdminSearchBar(
              onSearch: (query) => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => AdminSearchResults(query: query),
                ),
              ),
            ),
            const SizedBox(height: 18),
            SectionTitle(
              tr('Watumiaji na majukumu', 'Users & Roles'),
              subtitle: tr(
                'Akaunti mpya huanza kama Mtumiaji. Wape watumiaji jukumu la '
                    'Msimamizi au futa akaunti.',
                'New accounts default to User. Promote users to Admin or delete accounts.',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              onChanged: (value) => setState(() => filter = value),
              decoration: InputDecoration(
                hintText: tr('Chuja watumiaji', 'Filter users'),
                prefixIcon: Icon(Icons.filter_alt),
              ),
            ),
            const SizedBox(height: 12),
            if (loading)
              const Center(child: CircularProgressIndicator())
            else if (filtered.isEmpty)
              OrcaCard(
                child: Text(
                  tr('Hakuna mtumiaji aliyepatikana.', 'No users found.'),
                  style: TextStyle(color: orcaMuted),
                ),
              )
            else
              ...filtered.map((item) {
                final user = toMap(item);
                final id = _userId(user);
                final name =
                    user['full_name']?.toString() ?? tr('Mtumiaji', 'User');
                final role = _role(user);
                final isCurrentUser = id.isEmpty || id == currentUserId;
                final isSuperAdmin = role == 'super_admin';
                final isBusy = busyUserIds.contains(id);
                final protected = isCurrentUser || isSuperAdmin;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: OrcaCard(
                    child: Column(
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              backgroundColor: orcaRed,
                              foregroundColor: orcaBlack,
                              child: Text(
                                name.isNotEmpty ? name[0].toUpperCase() : 'U',
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    '${user['phone'] ?? '-'} • ${user['email'] ?? '-'}',
                                    style: const TextStyle(
                                      color: orcaMuted,
                                      fontSize: 12,
                                    ),
                                  ),
                                  if (isCurrentUser)
                                    Text(
                                      tr('Akaunti yako', 'Your account'),
                                      style: TextStyle(
                                        color: orcaRed,
                                        fontSize: 11,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            if (isBusy)
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    tooltip: tr(
                                      'Angalia taarifa za mtumiaji',
                                      'View user details',
                                    ),
                                    onPressed: () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            AdminUserDetailsPage(user: user),
                                      ),
                                    ),
                                    icon: const Icon(
                                      Icons.badge_outlined,
                                      color: orcaRed,
                                    ),
                                  ),
                                  const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  ),
                                ],
                              )
                            else
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    tooltip: tr(
                                      'Angalia taarifa za mtumiaji',
                                      'View user details',
                                    ),
                                    onPressed: () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            AdminUserDetailsPage(user: user),
                                      ),
                                    ),
                                    icon: const Icon(
                                      Icons.badge_outlined,
                                      color: orcaRed,
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: protected
                                        ? tr(
                                            'Akaunti hii haiwezi kufutwa hapa',
                                            'This account cannot be deleted here',
                                          )
                                        : tr('Futa mtumiaji', 'Delete user'),
                                    onPressed: protected
                                        ? null
                                        : () => deleteUser(user),
                                    icon: const Icon(
                                      Icons.delete_outline,
                                      color: Colors.redAccent,
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                        const Divider(color: Color(0xFF303944)),
                        Row(
                          children: [
                            Text(
                              tr('Jukumu', 'Role'),
                              style: TextStyle(color: orcaMuted),
                            ),
                            const Spacer(),
                            if (isSuperAdmin)
                              Text(
                                tr('Msimamizi mkuu', 'Super admin'),
                                style: TextStyle(color: orcaRed),
                              )
                            else
                              DropdownButton<String>(
                                value: role == 'admin' ? 'admin' : 'customer',
                                items: [
                                  DropdownMenuItem(
                                    value: 'customer',
                                    child: Text(tr('Mtumiaji (chaguo-msingi)',
                                        'User (default)')),
                                  ),
                                  DropdownMenuItem(
                                    value: 'admin',
                                    child: Text(tr('Msimamizi', 'Admin')),
                                  ),
                                ],
                                onChanged: protected || isBusy
                                    ? null
                                    : (value) => changeRole(user, value),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              }),
            if (!loading && hasMore)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: OutlinedButton.icon(
                  onPressed: moreLoading ? null : () => load(),
                  icon: moreLoading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.expand_more),
                  label: Text(
                    moreLoading
                        ? tr('Inapakia...', 'Loading...')
                        : tr('Ona zaidi', 'See more'),
                  ),
                ),
              ),
            if (!loading)
              Text(
                tr(
                  'Watumiaji ${users.length} wamepakiwa',
                  'Loaded ${users.length} users',
                ),
                textAlign: TextAlign.center,
                style: const TextStyle(color: orcaMuted),
              ),
          ],
        ),
      ),
    );
  }
}

class AdminUserDetailsPage extends StatefulWidget {
  final Map<String, dynamic> user;

  const AdminUserDetailsPage({super.key, required this.user});

  @override
  State<AdminUserDetailsPage> createState() => _AdminUserDetailsPageState();
}

class _AdminUserDetailsPageState extends State<AdminUserDetailsPage> {
  List<Map<String, dynamic>> linkedDevices = [];
  bool loadingDevices = true;
  String? devicesError;

  Map<String, dynamic>? identityDocument;
  bool loadingIdentity = true;
  bool revealIdentity = false;
  String? identityError;

  @override
  void initState() {
    super.initState();
    loadLinkedDevices();
    loadIdentity();
  }

  Future<void> loadIdentity({bool reveal = false}) async {
    setState(() {
      loadingIdentity = true;
      identityError = null;
    });

    try {
      final userId =
          (widget.user['id'] ?? widget.user['user_id'] ?? '').toString();

      if (userId.isEmpty) {
        throw Exception('Customer ID is missing.');
      }

      final result = await Api.adminIdentityDocument(
        userId,
        reveal: reveal,
      );

      if (!mounted) return;

      setState(() {
        identityDocument = result;
        revealIdentity = reveal;
      });
    } catch (error) {
      if (!mounted) return;

      final message = readableError(error);

      setState(() {
        if (message.toLowerCase().contains('identity document not found')) {
          identityDocument = null;
          identityError = null;
        } else {
          identityDocument = null;
          identityError = message;
        }
        revealIdentity = false;
      });
    } finally {
      if (mounted) {
        setState(() => loadingIdentity = false);
      }
    }
  }

  Future<void> loadLinkedDevices() async {
    setState(() {
      loadingDevices = true;
      devicesError = null;
    });

    try {
      final allDevices = await Api.adminDevices();
      if (!mounted) return;
      setState(() {
        linkedDevices =
            allDevices.map(toMap).where(_belongsToUser).toList(growable: false);
      });
    } catch (error) {
      if (mounted) setState(() => devicesError = readableError(error));
    } finally {
      if (mounted) setState(() => loadingDevices = false);
    }
  }

  String _digits(dynamic value) =>
      (value ?? '').toString().replaceAll(RegExp(r'\D'), '');

  bool _belongsToUser(Map<String, dynamic> device) {
    final userId =
        (widget.user['id'] ?? widget.user['user_id'] ?? '').toString();
    final deviceUserId =
        (device['customer_id'] ?? device['user_id'] ?? '').toString();
    if (userId.isNotEmpty && deviceUserId == userId) return true;

    final userPhone = _digits(widget.user['phone']);
    final devicePhone = _digits(
      device['phone'] ?? device['customer_phone'],
    );
    return userPhone.isNotEmpty && userPhone == devicePhone;
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: const TextStyle(color: orcaMuted),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 3,
            child: SelectableText(
              value.isEmpty ? tr('Haipo', 'Not available') : value,
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    watchAppLanguage(context);
    final fullName = (widget.user['full_name'] ??
            widget.user['username'] ??
            tr('Mtumiaji', 'User'))
        .toString();
    final username =
        (widget.user['username'] ?? widget.user['full_name'] ?? '').toString();

    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Taarifa za mtumiaji', 'User details')),
        actions: const [
          LanguageMenuButton(),
          ThemeModeButton(),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          SectionTitle(
            fullName,
            subtitle: tr(
              'Taarifa za akaunti na vitambulisho vilivyosajiliwa.',
              'Account and registered identity details.',
            ),
          ),
          const SizedBox(height: 16),
          OrcaCard(
            child: Column(
              children: [
                _detailRow(
                  tr('Jina kamili', 'Full name'),
                  widget.user['full_name']?.toString() ?? '',
                ),
                const Divider(height: 1),
                _detailRow(
                  tr('Jina la mtumiaji', 'Username'),
                  username,
                ),
                const Divider(height: 1),
                _detailRow(
                  tr('Namba ya simu', 'Phone number'),
                  widget.user['phone']?.toString() ?? '',
                ),
                const Divider(height: 1),
                _detailRow(
                  tr('Barua pepe', 'Email'),
                  widget.user['email']?.toString() ?? '',
                ),
                const Divider(height: 1),
                _detailRow(
                  tr('Jukumu', 'Role'),
                  tr(
                    switch ((widget.user['role'] ?? 'customer').toString()) {
                      'admin' => 'Msimamizi',
                      'super_admin' => 'Msimamizi mkuu',
                      _ => 'Mteja',
                    },
                    switch ((widget.user['role'] ?? 'customer').toString()) {
                      'admin' => 'Admin',
                      'super_admin' => 'Super admin',
                      _ => 'Customer',
                    },
                  ),
                ),
                const Divider(height: 1),
                _detailRow(
                  tr('Kitambulisho cha akaunti', 'Account ID'),
                  (widget.user['id'] ?? widget.user['user_id'] ?? '')
                      .toString(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: SectionTitle(
                  tr('Kitambulisho', 'Identity document'),
                  subtitle: tr(
                    'Taarifa iliyohifadhiwa kwa usalama kwenye seva.',
                    'Identity information securely stored on the server.',
                  ),
                ),
              ),
              if (identityDocument != null)
                IconButton(
                  tooltip: revealIdentity
                      ? tr('Ficha namba', 'Hide number')
                      : tr('Onyesha namba', 'Reveal number'),
                  onPressed: loadingIdentity
                      ? null
                      : () => loadIdentity(reveal: !revealIdentity),
                  icon: Icon(
                    revealIdentity
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (loadingIdentity)
            const OrcaCard(
              child: Center(child: CircularProgressIndicator()),
            )
          else if (identityError != null)
            OrcaCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(identityError!),
                  TextButton.icon(
                    onPressed: () => loadIdentity(),
                    icon: const Icon(Icons.refresh),
                    label: Text(tr('Jaribu tena', 'Try again')),
                  ),
                ],
              ),
            )
          else if (identityDocument == null)
            OrcaCard(
              child: Text(
                tr(
                  'Hakuna kitambulisho kilichosajiliwa.',
                  'No identity document has been registered.',
                ),
              ),
            )
          else
            OrcaCard(
              child: Column(
                children: [
                  _detailRow(
                    tr('Aina ya kitambulisho', 'Identity type'),
                    identityDocument!['identity_type'] == 'nida'
                        ? 'NIDA'
                        : 'Voter ID',
                  ),
                  const Divider(height: 1),
                  _detailRow(
                    tr('Namba ya kitambulisho', 'Identity number'),
                    (revealIdentity
                                ? identityDocument!['identity_number']
                                : identityDocument!['identity_number_masked'])
                            ?.toString() ??
                        '',
                  ),
                ],
              ),
            ),
          const SizedBox(height: 20),
          SectionTitle(tr('Vifaa vilivyosajiliwa', 'Registered devices')),
          const SizedBox(height: 12),
          if (loadingDevices)
            const Center(child: CircularProgressIndicator())
          else if (devicesError != null)
            OrcaCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(devicesError!),
                  TextButton.icon(
                    onPressed: loadLinkedDevices,
                    icon: const Icon(Icons.refresh),
                    label: Text(tr('Jaribu tena', 'Try again')),
                  ),
                ],
              ),
            )
          else if (linkedDevices.isEmpty)
            OrcaCard(
              child: Text(
                tr(
                  'Hakuna kifaa kilichounganishwa na akaunti hii.',
                  'No devices are linked to this account.',
                ),
              ),
            )
          else
            ...linkedDevices.map(
              (device) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: OrcaCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        device['device_label']?.toString() ??
                            tr('Kompyuta', 'PC'),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 5),
                      _detailRow(
                        tr('Namba ya kifaa', 'Device ID'),
                        (device['public_code'] ?? device['pc_id'] ?? '')
                            .toString(),
                      ),
                      _detailRow(
                        tr('Mfumo endeshi', 'Platform'),
                        device['platform']?.toString() ?? '',
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class AdminDevicesPage extends StatefulWidget {
  const AdminDevicesPage({super.key});

  @override
  State<AdminDevicesPage> createState() => _AdminDevicesPageState();
}

class _AdminDevicesPageState extends State<AdminDevicesPage> {
  List<dynamic> devices = [];
  final Set<String> deletingDeviceIds = {};
  bool loading = true;
  String filter = '';

  String _deviceId(Map<String, dynamic> device) =>
      (device['id'] ?? device['device_id'] ?? device['pc_id'] ?? '').toString();

  Future<void> load() async {
    setState(() => loading = true);
    try {
      devices = await Api.adminDevices();
    } catch (error) {
      if (mounted) showMessage(context, readableError(error));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> deleteDevice(Map<String, dynamic> device) async {
    final id = _deviceId(device);
    if (id.isEmpty || deletingDeviceIds.contains(id)) return;
    final name = device['device_label']?.toString() ?? 'this device';
    final confirmed = await _confirmAdminDelete(
      context,
      title: tr('Futa $name?', 'Delete $name?'),
      message: tr(
        'Hii itafuta rekodi ya kifaa kabisa.',
        'This will permanently delete the device record.',
      ),
    );
    if (!confirmed || !mounted) return;

    setState(() => deletingDeviceIds.add(id));
    try {
      await Api.deleteAdminDevice(id);
      if (!mounted) return;
      setState(
        () => devices.removeWhere((item) => _deviceId(toMap(item)) == id),
      );
      showMessage(context, tr('Kifaa kimefutwa.', 'Device deleted.'));
    } catch (error) {
      if (mounted) showMessage(context, readableError(error));
    } finally {
      if (mounted) setState(() => deletingDeviceIds.remove(id));
    }
  }

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  Widget build(BuildContext context) {
    watchAppLanguage(context);
    final filtered = devices
        .where(
          (device) => toMap(device)
              .values
              .join(' ')
              .toLowerCase()
              .contains(filter.toLowerCase()),
        )
        .toList();
    final active = devices
        .where(
          (device) =>
              (toMap(device)['status'] ?? '').toString().toLowerCase() ==
              'active',
        )
        .length;

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: load,
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            AdminSearchBar(
              onSearch: (query) => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => AdminSearchResults(query: query),
                ),
              ),
            ),
            const SizedBox(height: 18),
            SectionTitle(
              tr('Vifaa vyote', 'All Devices'),
              subtitle: tr(
                'Kagua na ufute vifaa vilivyosajiliwa.',
                'Review and delete registered devices.',
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: AdminMiniStat(
                    title: tr('Vifaa', 'Devices'),
                    value: devices.length,
                    icon: Icons.devices,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: AdminMiniStat(
                    title: tr('Vinavyotumika', 'Active'),
                    value: active,
                    icon: Icons.verified_user,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              onChanged: (value) => setState(() => filter = value),
              decoration: InputDecoration(
                hintText: tr('Tafuta vifaa', 'Search devices'),
                prefixIcon: Icon(Icons.search),
              ),
            ),
            const SizedBox(height: 12),
            if (loading)
              const Center(child: CircularProgressIndicator())
            else if (filtered.isEmpty)
              OrcaCard(
                child: Text(
                  tr('Hakuna kifaa kilichopatikana.', 'No devices found.'),
                  style: TextStyle(color: orcaMuted),
                ),
              )
            else
              ...filtered.map((item) {
                final device = toMap(item);
                final id = _deviceId(device);
                final isDeleting = deletingDeviceIds.contains(id);

                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: OrcaCard(
                    child: Row(
                      children: [
                        const Icon(Icons.laptop, color: orcaRed),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                device['device_label']?.toString() ?? 'PC',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                'ID: ${device['public_code'] ?? device['pc_id'] ?? '-'}',
                                style: const TextStyle(
                                  color: orcaMuted,
                                  fontSize: 12,
                                ),
                              ),
                              Text(
                                '${tr('Mteja', 'Customer')}: ${device['phone'] ?? device['customer_phone'] ?? '-'}',
                                style: const TextStyle(
                                  color: orcaMuted,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                        StatusPill(device['status']?.toString() ?? 'unknown'),
                        const SizedBox(width: 4),
                        if (isDeleting)
                          const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        else
                          IconButton(
                            tooltip: id.isEmpty
                                ? tr(
                                    'Kitambulisho cha kifaa hakipatikani',
                                    'Device ID is unavailable',
                                  )
                                : tr('Futa kifaa', 'Delete device'),
                            onPressed:
                                id.isEmpty ? null : () => deleteDevice(device),
                            icon: const Icon(
                              Icons.delete_outline,
                              color: Colors.redAccent,
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}

class AdminTransactionsPage extends StatefulWidget {
  const AdminTransactionsPage({super.key});
  @override
  State<AdminTransactionsPage> createState() => _AdminTransactionsPageState();
}

class _AdminTransactionsPageState extends State<AdminTransactionsPage> {
  List<dynamic> transactions = [];
  bool loading = true;
  String filter = '';
  Future<void> load() async {
    setState(() => loading = true);
    try {
      transactions = await Api.adminPayments();
    } catch (e) {
      if (mounted) showMessage(context, readableError(e));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  Widget build(BuildContext context) {
    watchAppLanguage(context);
    final list = transactions
        .where((t) => toMap(t)
            .values
            .join(' ')
            .toLowerCase()
            .contains(filter.toLowerCase()))
        .toList();
    return SafeArea(
        child: RefreshIndicator(
            onRefresh: load,
            child: ListView(padding: const EdgeInsets.all(18), children: [
              AdminSearchBar(
                  onSearch: (q) => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => AdminSearchResults(query: q)))),
              const SizedBox(height: 18),
              SectionTitle(
                tr('Miamala yote', 'All Transactions'),
                subtitle: tr(
                  'Miamala yote iliyofanyika.',
                  'All transactions processed.',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                  onChanged: (v) => setState(() => filter = v),
                  decoration: InputDecoration(
                      hintText: tr('Chuja miamala', 'Filter transactions'),
                      prefixIcon: Icon(Icons.search))),
              const SizedBox(height: 12),
              if (loading)
                const Center(child: CircularProgressIndicator())
              else if (list.isEmpty)
                OrcaCard(
                    child: Text(
                        tr(
                          'Hakuna muamala uliopatikana.',
                          'No transactions found.',
                        ),
                        style: TextStyle(color: orcaMuted)))
              else
                ...list.map((t) {
                  final m = toMap(t);
                  return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: OrcaCard(
                          child: Row(children: [
                        const Icon(Icons.receipt_long, color: orcaRed),
                        const SizedBox(width: 12),
                        Expanded(
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                              Text(money(m['amount']),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold)),
                              Text(m['reference']?.toString() ?? '-',
                                  style: const TextStyle(
                                      color: orcaMuted, fontSize: 12)),
                              Text(
                                  '${m['phone'] ?? m['full_name'] ?? ''} • ${formatDate(m['created_at'])}',
                                  style: const TextStyle(
                                      color: orcaMuted, fontSize: 11))
                            ])),
                        StatusPill(m['status']?.toString() ?? 'pending')
                      ])));
                })
            ])));
  }
}

class AdminSearchResults extends StatefulWidget {
  final String query;
  const AdminSearchResults({super.key, required this.query});
  @override
  State<AdminSearchResults> createState() => _AdminSearchResultsState();
}

class _AdminSearchResultsState extends State<AdminSearchResults> {
  List<dynamic> u = [], d = [], t = [];
  bool loading = true;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final x = await Future.wait([
        Api.adminUsers(limit: 500, offset: 0),
        Api.adminDevices(),
        Api.adminPayments()
      ]);
      u = x[0];
      d = x[1];
      t = x[2];
    } catch (e) {
      if (mounted) showMessage(context, readableError(e));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  bool matches(dynamic v) => toMap(v)
      .values
      .join(' ')
      .toLowerCase()
      .contains(widget.query.toLowerCase());
  @override
  Widget build(BuildContext context) {
    watchAppLanguage(context);
    final us = u.where(matches).toList(),
        ds = d.where(matches).toList(),
        ts = t.where(matches).toList();
    return Scaffold(
        appBar: AppBar(
          title: Text('${tr('Tafuta', 'Search')}: ${widget.query}'),
        ),
        body: loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(padding: const EdgeInsets.all(18), children: [
                SectionTitle('${tr('Watumiaji', 'Users')} (${us.length})'),
                ...us.map((v) => OrcaCard(
                    child: Text(toMap(v)['full_name']?.toString() ??
                        tr('Mtumiaji', 'User')))),
                const SizedBox(height: 16),
                SectionTitle('${tr('Vifaa', 'Devices')} (${ds.length})'),
                ...ds.map((v) => OrcaCard(
                    child: Text(toMap(v)['device_label']?.toString() ??
                        tr('Kifaa', 'Device')))),
                const SizedBox(height: 16),
                SectionTitle('${tr('Miamala', 'Transactions')} (${ts.length})'),
                ...ts.map((v) => OrcaCard(
                    child: Text(
                        '${money(toMap(v)['amount'])} ${toMap(v)['reference']?.toString() ?? ''}'))),
              ]));
  }
}

class LanguagePreference extends StatefulWidget {
  const LanguagePreference({super.key});
  @override
  State<LanguagePreference> createState() => _LanguagePreferenceState();
}

class _LanguagePreferenceState extends State<LanguagePreference> {
  Future<void> change(String? v) async {
    if (v == null) return;
    await updateLanguage(v);
    if (mounted) {
      showMessage(
        context,
        tr('Lugha imebadilishwa: Kiswahili', 'Language changed: English'),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    watchAppLanguage(context);
    return OrcaCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(
        tr('Lugha', 'Language'),
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 10),
      DropdownButtonFormField<String>(
          initialValue: appLanguage.value,
          decoration: InputDecoration(
              prefixIcon: Icon(Icons.language),
              labelText: tr('Lugha', 'Language')),
          items: [
            DropdownMenuItem(value: 'sw', child: Text('Kiswahili')),
            DropdownMenuItem(value: 'en', child: Text('English'))
          ],
          onChanged: change)
    ]));
  }
}

class AdminMiniStat extends StatelessWidget {
  final String title;
  final dynamic value;
  final IconData icon;
  const AdminMiniStat(
      {super.key,
      required this.title,
      required this.value,
      required this.icon});
  @override
  Widget build(BuildContext context) => OrcaCard(
      padding: const EdgeInsets.all(14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: orcaRed),
        const SizedBox(height: 8),
        Text(value.toString(),
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
        Text(title, style: const TextStyle(color: orcaMuted, fontSize: 12))
      ]));
}

class AdminOverviewCharts extends StatelessWidget {
  final double users;
  final double devices;
  final double loans;
  final double payments;
  final double outstanding;

  const AdminOverviewCharts({
    super.key,
    required this.users,
    required this.devices,
    required this.loans,
    required this.payments,
    required this.outstanding,
  });

  @override
  Widget build(BuildContext context) {
    watchAppLanguage(context);
    final metrics = [
      _ScatterMetric(tr('Watumiaji', 'Users'), users),
      _ScatterMetric(tr('Vifaa', 'Devices'), devices),
      _ScatterMetric(tr('Mikopo', 'Loans'), loans),
      _ScatterMetric(tr('Malipo (TZS)', 'Payments (TZS)'), payments),
      _ScatterMetric(
          tr('Deni lililosalia (TZS)', 'Outstanding (TZS)'), outstanding),
    ];
    final maxValue = metrics.fold<double>(
      1,
      (largest, metric) => largest > metric.value ? largest : metric.value,
    );

    return OrcaCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr('UCHAMBUZI WA TAKWIMU ZA MFUMO', 'SYSTEM METRICS ANALYSIS'),
            style: TextStyle(
              color: orcaMuted,
              fontSize: 11,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            tr(
              'Ulinganisho wa takwimu kwa kipimo kikubwa zaidi',
              'Snapshot comparison relative to the largest metric',
            ),
            style: TextStyle(color: orcaMuted, fontSize: 12),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 190,
            child: CustomPaint(
              painter: _ScatterPlotPainter(metrics, maxValue),
              child: const SizedBox.expand(),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final metric in metrics)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: orcaSurface,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${metric.label}: ${metric.value.toStringAsFixed(0)}',
                    style: const TextStyle(fontSize: 11),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ScatterMetric {
  final String label;
  final double value;

  const _ScatterMetric(this.label, this.value);
}

class _ScatterPlotPainter extends CustomPainter {
  final List<_ScatterMetric> metrics;
  final double maxValue;

  const _ScatterPlotPainter(this.metrics, this.maxValue);

  @override
  void paint(Canvas canvas, Size size) {
    const left = 38.0;
    const right = 10.0;
    const top = 8.0;
    const bottom = 8.0;
    final plotWidth = size.width - left - right;
    final plotHeight = size.height - top - bottom;
    final gridPaint = Paint()
      ..color = const Color(0xFF303944)
      ..strokeWidth = 1;
    final dotPaint = Paint()..color = orcaRed;

    for (var index = 0; index <= 4; index++) {
      final ratio = index / 4;
      final y = top + plotHeight * (1 - ratio);
      canvas.drawLine(
          Offset(left, y), Offset(size.width - right, y), gridPaint);
      final label = TextPainter(
        text: TextSpan(
          text: '${(ratio * 100).round()}',
          style: const TextStyle(color: orcaMuted, fontSize: 9),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      label.paint(canvas, Offset(0, y - label.height / 2));
    }

    if (metrics.isEmpty) return;
    for (var index = 0; index < metrics.length; index++) {
      final xRatio = metrics.length == 1 ? 0.5 : index / (metrics.length - 1);
      final yRatio = (metrics[index].value / maxValue).clamp(0.0, 1.0);
      final point = Offset(
        left + plotWidth * xRatio,
        top + plotHeight * (1 - yRatio),
      );
      canvas.drawCircle(
          point, 7, dotPaint..color = orcaRed.withValues(alpha: 0.18));
      canvas.drawCircle(point, 4, dotPaint..color = orcaRed);
    }
  }

  @override
  bool shouldRepaint(covariant _ScatterPlotPainter oldDelegate) {
    return oldDelegate.maxValue != maxValue ||
        oldDelegate.metrics.length != metrics.length ||
        oldDelegate.metrics.asMap().entries.any(
              (entry) =>
                  entry.value.label != oldDelegate.metrics[entry.key].label ||
                  entry.value.value != oldDelegate.metrics[entry.key].value,
            );
  }
}

// ============================================================
// ADMIN REGISTER PC
// ============================================================

class AdminRegisterPC extends StatefulWidget {
  const AdminRegisterPC({super.key});

  @override
  State<AdminRegisterPC> createState() => _AdminRegisterPCState();
}

class _AdminRegisterPCState extends State<AdminRegisterPC> {
  final identitySectionKey = GlobalKey();
  final phoneController = TextEditingController();
  final identityNumberController = TextEditingController();
  final deviceController = TextEditingController();
  final principalController = TextEditingController();
  final depositController = TextEditingController();
  final installmentController = TextEditingController();

  String platform = 'windows';
  String identityType = 'nida';
  bool loading = false;

  Future<void> submit() async {
    if (identityNumberController.text.trim().isEmpty) {
      showMessage(
        context,
        tr(
          'Weka namba ya NIDA au kitambulisho cha mpiga kura.',
          'Enter a NIDA or voter ID number.',
        ),
      );
      return;
    }

    final principal = double.tryParse(principalController.text);
    final deposit = double.tryParse(depositController.text);
    final installment = double.tryParse(installmentController.text);

    if (phoneController.text.trim().isEmpty ||
        identityNumberController.text.trim().isEmpty ||
        deviceController.text.trim().isEmpty ||
        principal == null ||
        deposit == null ||
        installment == null) {
      showMessage(
        context,
        tr('Jaza taarifa zote kwa usahihi.', 'Complete all fields correctly.'),
      );
      return;
    }

    setState(() => loading = true);

    try {
      final result = toMap(
        await Api.registerPC(
          phone: phoneController.text,
          deviceLabel: deviceController.text,
          platform: platform,
          identityType: identityType,
          identityNumber: identityNumberController.text,
          principal: principal,
          deposit: deposit,
          installment: installment,
        ),
      );

      if (!mounted) return;

      final device = toMap(result['device']);
      final loan = toMap(result['loan']);
      final customer = toMap(result['customer']);

      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          backgroundColor: orcaCard,
          title: Text(tr('Kompyuta imesajiliwa', 'PC registered')),
          content: Text(
            tr(
              'Mteja: ${customer['full_name'] ?? '-'}\n'
                  'Kitambulisho cha PC: ${device['pc_id'] ?? '-'}\n'
                  'Kitambulisho cha mkopo: ${loan['id'] ?? '-'}\n'
                  'Salio: ${money(loan['balance_amount'])}',
              'Customer: ${customer['full_name'] ?? '-'}\n'
                  'PC ID: ${device['pc_id'] ?? '-'}\n'
                  'Loan ID: ${loan['id'] ?? '-'}\n'
                  'Balance: ${money(loan['balance_amount'])}',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(tr('IMEISHA', 'DONE')),
            ),
          ],
        ),
      );

      phoneController.clear();
      identityNumberController.clear();
      deviceController.clear();
      principalController.clear();
      depositController.clear();
      installmentController.clear();
    } catch (e) {
      if (mounted) showMessage(context, readableError(e));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  void dispose() {
    phoneController.dispose();
    identityNumberController.dispose();
    deviceController.dispose();
    principalController.dispose();
    depositController.dispose();
    installmentController.dispose();
    super.dispose();
  }

  Widget amountField(
    String label,
    TextEditingController controller,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextField(
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: const Icon(Icons.payments_outlined),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    watchAppLanguage(context);
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          AdminSearchBar(
              onSearch: (q) => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => AdminSearchResults(query: q)))),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: SectionTitle(
                  tr('Sajili kompyuta mpya', 'Register new PC'),
                  subtitle: tr(
                    'Sajili mteja, kifaa na mkopo wake.',
                    'Register a customer, device and loan.',
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ActionChip(
                avatar: const Icon(Icons.badge_outlined, size: 18),
                label: Text(tr('Kitambulisho', 'Identity')),
                onPressed: () {
                  final target = identitySectionKey.currentContext;
                  if (target != null) {
                    Scrollable.ensureVisible(
                      target,
                      duration: const Duration(milliseconds: 300),
                      alignment: 0.2,
                    );
                  }
                },
              ),
            ],
          ),
          const SizedBox(height: 22),
          Text(
            tr('TAARIFA ZA MTEJA', 'CUSTOMER INFORMATION'),
            style: const TextStyle(
              color: orcaRed,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: phoneController,
            keyboardType: TextInputType.phone,
            decoration: InputDecoration(
              labelText: tr('Namba ya simu ya mteja', 'Customer phone number'),
              prefixIcon: Icon(Icons.phone),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            key: identitySectionKey,
            children: [
              const Icon(Icons.badge_outlined, color: orcaRed),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  tr('KITAMBULISHO CHA MTEJA', 'CUSTOMER IDENTITY'),
                  style: const TextStyle(
                    color: orcaRed,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                avatar: const Icon(Icons.credit_card, size: 17),
                label: const Text('NIDA'),
                selected: identityType == 'nida',
                onSelected: (_) => setState(() => identityType = 'nida'),
              ),
              ChoiceChip(
                avatar: const Icon(Icons.how_to_vote_outlined, size: 17),
                label: Text(
                  tr('Kitambulisho cha Mpiga Kura', 'Voter ID'),
                ),
                selected: identityType == 'voter',
                onSelected: (_) => setState(() => identityType = 'voter'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: identityNumberController,
            textCapitalization: TextCapitalization.characters,
            decoration: InputDecoration(
              labelText: identityType == 'nida'
                  ? tr('Namba ya NIDA', 'NIDA number')
                  : tr(
                      'Namba ya kitambulisho cha mpiga kura',
                      'Voter ID number',
                    ),
              prefixIcon: const Icon(Icons.numbers_outlined),
            ),
          ),
          const SizedBox(height: 22),
          Text(
            tr('TAARIFA ZA KIFAA', 'DEVICE INFORMATION'),
            style: TextStyle(
              color: orcaRed,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: deviceController,
            decoration: InputDecoration(
              labelText: tr('Jina / modeli ya PC', 'PC name / model'),
              prefixIcon: Icon(Icons.laptop),
            ),
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            initialValue: platform,
            dropdownColor: orcaCard,
            decoration: InputDecoration(
              labelText: tr('Mfumo endeshi', 'Platform'),
              prefixIcon: Icon(Icons.computer),
            ),
            items: [
              DropdownMenuItem(value: 'windows', child: Text('Windows')),
              DropdownMenuItem(value: 'linux', child: Text('Linux')),
              DropdownMenuItem(value: 'android', child: Text('Android')),
              DropdownMenuItem(
                value: 'other',
                child: Text(tr('Nyingine', 'Other')),
              ),
            ],
            onChanged: (value) {
              if (value != null) setState(() => platform = value);
            },
          ),
          const SizedBox(height: 22),
          Text(
            tr('TAARIFA ZA MKOPO', 'LOAN INFORMATION'),
            style: TextStyle(
              color: orcaRed,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 12),
          amountField(tr('Kiasi cha mkopo (TZS)', 'Principal amount (TZS)'),
              principalController),
          amountField(tr('Kiasi cha awali (TZS)', 'Deposit amount (TZS)'),
              depositController),
          amountField(tr('Kiasi cha awamu (TZS)', 'Installment amount (TZS)'),
              installmentController),
          const SizedBox(height: 10),
          PrimaryButton(
            label:
                tr('SAJILI PC NA TENGENEZA MKOPO', 'REGISTER PC & CREATE LOAN'),
            icon: Icons.add_circle_outline,
            loading: loading,
            onPressed: submit,
          ),
          const SizedBox(height: 18),
          Text(
            tr(
              'Mteja lazima awe na akaunti ya ORCA kabla ya kusajiliwa '
                  'kwa kompyuta.',
              'The customer must have an ORCA account before a PC can be registered.',
            ),
            style: TextStyle(color: orcaMuted, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// PROFILE SCREEN
// ============================================================

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final nameController = TextEditingController();
  final avatarController = TextEditingController();

  @override
  void initState() {
    super.initState();
    nameController.text = Api.user?['full_name']?.toString() ?? '';
    avatarController.text = Api.user?['avatar_url']?.toString() ?? '';
  }

  @override
  void dispose() {
    nameController.dispose();
    avatarController.dispose();
    super.dispose();
  }

  Future<void> signOut() async {
    await Api.logout();

    if (!mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  Future<void> editProfile() async {
    nameController.text = Api.user?['full_name']?.toString() ?? '';
    avatarController.text = Api.user?['avatar_url']?.toString() ?? '';

    final shouldSave = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: orcaCard,
        title: Text(tr('Hariri wasifu', 'Edit profile')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              autofocus: true,
              decoration: InputDecoration(
                labelText: tr('Jina la mtumiaji / jina la kuonyesha',
                    'Username / display name'),
                prefixIcon: Icon(Icons.person_outline),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: avatarController,
              keyboardType: TextInputType.url,
              decoration: InputDecoration(
                labelText: tr('URL ya picha ya wasifu (si lazima)',
                    'Avatar image URL (optional)'),
                prefixIcon: Icon(Icons.image_outlined),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(tr('GHAIRI', 'CANCEL')),
          ),
          TextButton(
            onPressed: () {
              final name = nameController.text.trim();
              final url = avatarController.text.trim();
              final uri = Uri.tryParse(url);

              if (name.isEmpty) {
                showMessage(
                  dialogContext,
                  tr('Jina la mtumiaji haliwezi kuwa tupu.',
                      'Username cannot be empty.'),
                );
                return;
              }
              if (url.isNotEmpty &&
                  (uri == null ||
                      !['http', 'https'].contains(uri.scheme) ||
                      uri.host.isEmpty)) {
                showMessage(
                  dialogContext,
                  tr('Weka URL sahihi ya picha ya wasifu.',
                      'Enter a valid avatar image URL.'),
                );
                return;
              }

              Navigator.pop(dialogContext, true);
            },
            child: Text(tr('HIFADHI', 'SAVE')),
          ),
        ],
      ),
    );

    if (shouldSave != true) return;

    final updatedUser = <String, dynamic>{
      ...?Api.user,
      'full_name': nameController.text.trim(),
      'avatar_url': avatarController.text.trim(),
    };

    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setString('orca_user', jsonEncode(updatedUser));
      if (!mounted) return;
      setState(() => Api.user = updatedUser);
      showMessage(
        context,
        tr('Wasifu umehifadhiwa kwenye kifaa hiki.',
            'Profile saved on this device.'),
      );
    } catch (error) {
      if (mounted) {
        showMessage(
          context,
          tr(
            'Wasifu haukuweza kuhifadhiwa: ${readableError(error)}',
            'Could not save profile: ${readableError(error)}',
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    watchAppLanguage(context);
    final currentUser = Api.user ?? {};

    final name = currentUser['full_name']?.toString() ??
        tr('Mtumiaji wa ORCA', 'ORCA User');
    final avatarUrl = currentUser['avatar_url']?.toString() ?? '';
    final phone = currentUser['phone']?.toString() ?? '-';
    final email = currentUser['email']?.toString() ?? '-';
    final role = currentUser['role']?.toString() ?? 'customer';
    final roleLabel = switch (role) {
      'admin' => tr('Msimamizi', 'Admin'),
      'super_admin' => tr('Msimamizi mkuu', 'Super admin'),
      _ => tr('Mteja', 'Customer'),
    };
    final id = currentUser['id']?.toString() ?? '-';
    final isAdmin = role == 'admin' || role == 'super_admin';

    final initial = name.trim().isNotEmpty ? name.trim()[0].toUpperCase() : 'O';

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          if (!isAdmin) ...[
            const OrcaLogo(size: 45),
            const SizedBox(height: 25),
          ],
          SectionTitle(
            tr('Wasifu wangu', 'My profile'),
            subtitle: tr(
              'Taarifa za akaunti yako ya ORCA.',
              'Your ORCA account details.',
            ),
          ),
          const SizedBox(height: 25),
          OrcaCard(
            child: Column(
              children: [
                _ProfileAvatar(url: avatarUrl, initial: initial),
                const SizedBox(height: 14),
                Text(
                  name,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                StatusPill(role),
                const SizedBox(height: 10),
                TextButton.icon(
                  onPressed: editProfile,
                  icon: const Icon(Icons.edit_outlined),
                  label:
                      Text(tr('Hariri jina na picha', 'Edit name and avatar')),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          OrcaCard(
            child: Column(
              children: [
                profileItem(Icons.badge_outlined,
                    tr('Namba ya mtumiaji', 'User ID'), id),
                const Divider(color: Color(0xFF303944)),
                profileItem(Icons.person_outline,
                    tr('Jina la mtumiaji', 'Username'), name),
                const Divider(color: Color(0xFF303944)),
                profileItem(Icons.phone_outlined, tr('Simu', 'Phone'), phone),
                const Divider(color: Color(0xFF303944)),
                profileItem(
                    Icons.email_outlined, tr('Barua pepe', 'Email'), email),
                const Divider(color: Color(0xFF303944)),
                profileItem(Icons.admin_panel_settings_outlined,
                    tr('Jukumu', 'Role'), roleLabel),
              ],
            ),
          ),
          const SizedBox(height: 16),
          OrcaCard(
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.lock_outline, color: orcaMuted),
              title: Text(tr('Badilisha nenosiri', 'Change password')),
              subtitle: Text(
                tr(
                  'Kubadilisha nenosiri kunahitaji msaada kutoka kwa seva ya '
                      'akaunti ya ORCA. Kwa sasa programu hii huhifadhi jina la '
                      'kuonyesha na picha kwenye kifaa hiki pekee.',
                  'Password changes require support from the ORCA account '
                      'server. This app currently saves only your display name '
                      'and avatar on this device.',
                ),
                style: TextStyle(color: orcaMuted, height: 1.4),
              ),
            ),
          ),
          const SizedBox(height: 25),
          PrimaryButton(
            label: tr('TENGA', 'LOG OUT'),
            icon: Icons.logout,
            onPressed: signOut,
          ),
          const SizedBox(height: 20),
          Center(
            child: Text(
              tr('ORCA FINANCING • Mikopo salama ya kompyuta',
                  'ORCA FINANCING • Secure PC Financing'),
              style: TextStyle(
                color: orcaMuted,
                fontSize: 11,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget profileItem(IconData icon, String title, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Icon(icon, color: orcaRed),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(color: orcaMuted),
            ),
          ),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
