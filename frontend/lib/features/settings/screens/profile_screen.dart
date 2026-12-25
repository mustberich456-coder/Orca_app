/// ORCA Financing - Profile Screen
library orca_frontend.features.settings.screens.profile_screen;

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:orca_frontend/core/constants/app_constants.dart';
import 'package:orca_frontend/core/localization/language_notifier.dart';
import 'package:orca_frontend/core/storage/shared_prefs.dart';
import 'package:orca_frontend/core/utils/helpers.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:orca_frontend/features/auth/screens/login_screen.dart';
import 'package:orca_frontend/features/settings/controllers/settings_controller.dart';
import 'package:orca_frontend/shared/services/session_service.dart';
import 'package:orca_frontend/shared/widgets/orca_card.dart';
import 'package:orca_frontend/shared/widgets/orca_logo.dart';
import 'package:orca_frontend/shared/widgets/primary_button.dart';
import 'package:orca_frontend/shared/widgets/profile_avatar.dart';
import 'package:orca_frontend/shared/widgets/section_title.dart';
import 'package:orca_frontend/shared/widgets/status_pill.dart';

/// User profile screen.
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
    _controller = SettingsController(
      sessionService: SessionService(),
    );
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

  @override
  Widget build(BuildContext context) {
    final currentUser = _controller.user.isNotEmpty ? _controller.user : {};

    final name = currentUser['full_name']?.toString() ??
        tr('Mtumiaji wa ORCA', 'ORCA User');
    final avatarUrl = currentUser['avatar_url']?.toString() ?? '';
    final phone = currentUser['phone']?.toString() ?? '-';
    final email = currentUser['email']?.toString() ?? '-';
    final role = currentUser['role']?.toString() ?? 'customer';
    final roleLabel = switch (role) {
      'admin' => tr('Msimamizi', 'Admin'),
      'super_admin' => tr('MSIMAMIZI MKUU', 'Super admin'),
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
                ProfileAvatar(url: avatarUrl, initial: initial),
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
                  onPressed: () {
                    nameController.text = name;
                    avatarController.text = avatarUrl;
                    _showEditDialog(context);
                  },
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

  void _showEditDialog(BuildContext context) {
    showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF191F27),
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
        _controller.user.clear();
        _controller.user.addAll(updatedUser);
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
    });
  }
}
