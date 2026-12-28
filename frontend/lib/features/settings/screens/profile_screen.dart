/// ORCA Financing - Profile Screen
library orca_frontend.features.settings.screens.profile_screen;

import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:orca_frontend/core/constants/app_constants.dart';
import 'package:orca_frontend/core/localization/language_notifier.dart';
import 'package:orca_frontend/core/localization/language_scope.dart';
import 'package:orca_frontend/core/utils/helpers.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:orca_frontend/features/auth/screens/login_screen.dart';
import 'package:orca_frontend/features/settings/controllers/settings_controller.dart';
import 'package:orca_frontend/shared/services/session_service.dart';
import 'package:orca_frontend/shared/widgets/orca_card.dart';
import 'package:orca_frontend/shared/widgets/primary_button.dart';
import 'package:orca_frontend/shared/widgets/profile_avatar.dart';
import 'package:orca_frontend/shared/widgets/status_pill.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final nameController = TextEditingController();
  final avatarController = TextEditingController();
  late final SettingsController _controller;

  @override
  void initState() {
    super.initState();
    _controller = SettingsController(sessionService: SessionService());
    _controller.loadUser();
    nameController.text = _controller.user['full_name']?.toString() ?? '';
    avatarController.text = _controller.user['avatar_url']?.toString() ?? '';
  }

  Future<void> signOut() async {
    await _controller.logout();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    watchAppLanguage(context);
    final u = _controller.user.isNotEmpty ? _controller.user : {};
    final name =
        u['full_name']?.toString() ?? tr('Mtumiaji wa ORCA', 'ORCA User');
    final avatarUrl = u['avatar_url']?.toString() ?? '';
    final phone = u['phone']?.toString() ?? '-';
    final email = u['email']?.toString() ?? '-';
    final role = u['role']?.toString() ?? 'customer';
    final id = u['id']?.toString() ?? '-';
    final roleLabel = switch (role) {
      'admin' => tr('Msimamizi', 'Admin'),
      'super_admin' => tr('Msimamizi Mkuu', 'Super Admin'),
      _ => tr('Mteja', 'Customer'),
    };
    final initial = name.trim().isNotEmpty ? name.trim()[0].toUpperCase() : 'O';

    return Scaffold(
      backgroundColor: orcaBlack,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 22),
          children: [
            // ── Title ──────────────────────────────────────────────────
            Text(
              tr('Wasifu', 'Profile'),
              style: TextStyle(
                color: orcaText,
                fontSize: 24,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              tr('Taarifa za akaunti yako.', 'Your account details.'),
              style: TextStyle(color: orcaMuted, fontSize: 13),
            ),
            const SizedBox(height: 28),

            // ── Avatar hero ────────────────────────────────────────────
            Center(
              child: Stack(
                alignment: Alignment.bottomRight,
                children: [
                  Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: orcaRed.withValues(alpha: 0.5),
                        width: 2.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: orcaRed.withValues(alpha: 0.2),
                          blurRadius: 20,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: ProfileAvatar(url: avatarUrl, initial: initial),
                  ),
                  GestureDetector(
                    onTap: () {
                      nameController.text = name;
                      avatarController.text = avatarUrl;
                      _showEditDialog(context);
                    },
                    child: Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [orcaGradStart, orcaGradEnd],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        shape: BoxShape.circle,
                        border: Border.all(color: orcaBlack, width: 2),
                      ),
                      child: const Icon(Icons.edit_rounded,
                          color: Colors.white, size: 14),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            Center(
              child: Text(
                name,
                style: TextStyle(
                  color: orcaText,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(height: 6),
            const Center(child: SizedBox(height: 4)),
            Center(child: StatusPill(role)),

            const SizedBox(height: 28),

            // ── Info Card ──────────────────────────────────────────────
            OrcaCard(
              color: orcaCard,
              child: Column(
                children: [
                  _ProfileRow(
                    icon: Icons.badge_outlined,
                    label: tr('ID', 'User ID'),
                    value: id,
                  ),
                  _divider(),
                  _ProfileRow(
                    icon: Icons.person_outline_rounded,
                    label: tr('Jina', 'Name'),
                    value: name,
                  ),
                  _divider(),
                  _ProfileRow(
                    icon: Icons.phone_outlined,
                    label: tr('Simu', 'Phone'),
                    value: phone,
                  ),
                  _divider(),
                  _ProfileRow(
                    icon: Icons.email_outlined,
                    label: tr('Barua pepe', 'Email'),
                    value: email,
                  ),
                  _divider(),
                  _ProfileRow(
                    icon: Icons.admin_panel_settings_outlined,
                    label: tr('Jukumu', 'Role'),
                    value: roleLabel,
                    valueColor: orcaRed,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // ── Password note ──────────────────────────────────────────
            OrcaCard(
              color: orcaCard,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: orcaMuted.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(Icons.lock_outline_rounded,
                        color: orcaMuted, size: 20),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tr('Badilisha nenosiri', 'Change password'),
                          style: TextStyle(
                            color: orcaText,
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          tr(
                            'Kubadilisha nenosiri kunahitaji msaada wa seva.',
                            'Password changes require server support.',
                          ),
                          style: TextStyle(
                              color: orcaMuted, fontSize: 12, height: 1.4),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 28),

            // ── Logout ─────────────────────────────────────────────────
            PrimaryButton(
              label: tr('TENGA', 'SIGN OUT'),
              icon: Icons.logout_rounded,
              onPressed: signOut,
            ),

            const SizedBox(height: 20),
            Center(
              child: Text(
                'ORCA FINANCING v2.0',
                style: TextStyle(color: orcaMuted, fontSize: 11),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _divider() => Container(
        height: 0.8,
        color: kDividerColor,
        margin: const EdgeInsets.symmetric(vertical: 2),
      );

  void _showEditDialog(BuildContext context) {
    showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: orcaCardAlt,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(tr('Hariri wasifu', 'Edit profile'),
            style: TextStyle(color: orcaText, fontWeight: FontWeight.w700)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              autofocus: true,
              style: TextStyle(color: orcaText),
              decoration: InputDecoration(
                labelText: tr('Jina', 'Display name'),
                prefixIcon: Icon(Icons.person_outline, color: orcaMuted),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: avatarController,
              keyboardType: TextInputType.url,
              style: TextStyle(color: orcaText),
              decoration: InputDecoration(
                labelText: tr('URL ya picha', 'Avatar URL (optional)'),
                prefixIcon: Icon(Icons.image_outlined, color: orcaMuted),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(tr('GHAIRI', 'CANCEL'),
                style: TextStyle(color: orcaMuted)),
          ),
          TextButton(
            onPressed: () {
              final n = nameController.text.trim();
              final url = avatarController.text.trim();
              final uri = Uri.tryParse(url);
              if (n.isEmpty) {
                showMessage(
                  dialogContext,
                  tr('Jina haliwezi kuwa tupu.', 'Name cannot be empty.'),
                );
                return;
              }
              if (url.isNotEmpty &&
                  (uri == null ||
                      !['http', 'https'].contains(uri.scheme) ||
                      uri.host.isEmpty)) {
                showMessage(
                  dialogContext,
                  tr('Weka URL sahihi.', 'Enter a valid image URL.'),
                );
                return;
              }
              Navigator.pop(dialogContext, true);
            },
            child: Text(tr('HIFADHI', 'SAVE'),
                style: const TextStyle(
                    color: orcaRed, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    ).then((shouldSave) async {
      if (shouldSave != true) return;
      final updatedUser = <String, dynamic>{
        ..._controller.user,
        'full_name': nameController.text.trim(),
        'avatar_url': avatarController.text.trim(),
      };
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('orca_user', jsonEncode(updatedUser));
        if (!mounted) return;
        _controller.user
          ..clear()
          ..addAll(updatedUser);
        setState(() {});
        showMessage(
          context,
          tr('Wasifu umehifadhiwa.', 'Profile saved.'),
        );
      } catch (error) {
        if (mounted) showMessage(context, readableError(error));
      }
    });
  }
}

class _ProfileRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  const _ProfileRow({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Icon(icon, color: orcaRed, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child:
                Text(label, style: TextStyle(color: orcaMuted, fontSize: 13)),
          ),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                color: valueColor ?? orcaText,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
