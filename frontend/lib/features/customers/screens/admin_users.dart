/// ORCA Financing - Admin Users Screen
library orca_frontend.features.customers.screens.admin_users;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:orca_frontend/core/constants/app_constants.dart';
import 'package:orca_frontend/core/localization/language_notifier.dart';
import 'package:orca_frontend/core/network/api_client.dart';
import 'package:orca_frontend/core/utils/helpers.dart';
import 'package:orca_frontend/features/customers/controllers/customers_controller.dart';
import 'package:orca_frontend/features/customers/screens/admin_user_details.dart';
import 'package:orca_frontend/features/search/screens/admin_search_results.dart';
import 'package:orca_frontend/shared/models/shared_models.dart';
import 'package:orca_frontend/shared/services/api_service.dart';
import 'package:orca_frontend/shared/services/session_service.dart';
import 'package:orca_frontend/shared/widgets/admin_search_bar.dart';
import 'package:orca_frontend/shared/widgets/orca_card.dart';
import 'package:orca_frontend/shared/widgets/section_title.dart';
import 'package:orca_frontend/shared/widgets/status_pill.dart';

/// Admin users and roles management screen.
class AdminUsersPage extends StatefulWidget {
  const AdminUsersPage({super.key});

  @override
  State<AdminUsersPage> createState() => _AdminUsersPageState();
}

class _AdminUsersPageState extends State<AdminUsersPage> {
  late final CustomersController _controller;
  final Set<String> busyUserIds = {};
  bool loading = true;
  bool moreLoading = false;
  bool hasMore = true;
  String filter = '';

  String _userId(Map<String, dynamic> user) =>
      (user['id'] ?? user['user_id'] ?? '').toString();

  @override
  void initState() {
    super.initState();
    _controller = CustomersController(
      apiService: ApiService(
        client: ApiClient(token: null, onUnauthorized: () {}),
        session: SessionService(),
      ),
    );
    _controller.load(reset: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> load({bool reset = false}) async {
    await _controller.load(reset: reset);
    if (!mounted) return;
    setState(() {
      loading = _controller.loading;
      moreLoading = _controller.moreLoading;
      hasMore = _controller.hasMore;
    });
  }

  Future<void> changeRole(Map<String, dynamic> user, String? role) async {
    if (role == null) return;
    final id = _userId(user);
    if (id.isEmpty || busyUserIds.contains(id)) return;

    setState(() => busyUserIds.add(id));
    try {
      final userObj = User(
        id: user['id']?.toString(),
        userId: user['user_id']?.toString(),
        fullName: user['full_name']?.toString(),
        username: user['username']?.toString(),
        phone: user['phone']?.toString(),
        email: user['email']?.toString(),
        role: user['role']?.toString(),
        avatarUrl: user['avatar_url']?.toString(),
      );
      await _controller.changeRole(userObj, role);
      if (!mounted) return;
      final index = _controller.users.indexWhere(
        (u) => _controller.userIdOf(u) == id,
      );
      if (index >= 0) {
        final existing = _controller.users[index];
        setState(() {
          _controller.users[index] = User(
            id: existing.id,
            userId: existing.userId,
            fullName: existing.fullName,
            username: existing.username,
            phone: existing.phone,
            email: existing.email,
            role: role,
            avatarUrl: existing.avatarUrl,
          );
        });
      }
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
      final userObj = User(
        id: user['id']?.toString(),
        userId: user['user_id']?.toString(),
        fullName: user['full_name']?.toString(),
        username: user['username']?.toString(),
        phone: user['phone']?.toString(),
        email: user['email']?.toString(),
        role: user['role']?.toString(),
        avatarUrl: user['avatar_url']?.toString(),
      );
      await _controller.deleteUser(userObj);
      if (!mounted) return;
      showMessage(context, tr('Mtumiaji amefutwa.', 'User deleted.'));
    } catch (error) {
      if (mounted) showMessage(context, readableError(error));
    } finally {
      if (mounted) setState(() => busyUserIds.remove(id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = '-';
    final filtered = _controller.filtered;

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
                'New accounts default to User. Promote users to Admin or delete accounts.',
                'New accounts default to User. Promote users to Admin or delete accounts.',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              onChanged: (value) {
                _controller.setFilter(value);
                setState(() => filter = value);
              },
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
              ...filtered.map((user) {
                final id = _controller.userIdOf(user);
                final name =
                    user.fullName?.toString() ?? tr('Mtumiaji', 'User');
                final role = _controller.roleOf(user);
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
                              foregroundColor: const Color(0xFF080A0D),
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
                                    '${user.phone ?? '-'} • ${user.email ?? '-'}',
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
                                            AdminUserDetailsPage(user: user.toMap()),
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
                                            AdminUserDetailsPage(user: user.toMap()),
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
                                        : () => deleteUser(user.toMap()),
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
                                    : (value) => changeRole(user.toMap(), value),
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
                  'Watumiaji ${_controller.users.length} wamepakiwa',
                  'Loaded ${_controller.users.length} users',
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

Future<bool> _confirmAdminDelete(
  BuildContext context, {
  required String title,
  required String message,
}) async {
  return await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          backgroundColor: const Color(0xFF191F27),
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
