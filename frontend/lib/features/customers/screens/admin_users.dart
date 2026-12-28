/// ORCA Financing - Admin Users Screen
library orca_frontend.features.customers.screens.admin_users;

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:orca_frontend/core/constants/app_constants.dart';
import 'package:orca_frontend/core/localization/language_notifier.dart';
import 'package:orca_frontend/core/localization/language_scope.dart';
import 'package:orca_frontend/core/network/api_client.dart';
import 'package:orca_frontend/core/utils/helpers.dart';
import 'package:orca_frontend/features/customers/controllers/customers_controller.dart';
import 'package:orca_frontend/features/customers/screens/admin_user_details.dart';
import 'package:orca_frontend/features/search/screens/admin_search_results.dart';
import 'package:orca_frontend/shared/models/shared_models.dart';
import 'package:orca_frontend/shared/services/api_service.dart';
import 'package:orca_frontend/shared/services/session_service.dart';
import 'package:orca_frontend/shared/widgets/orca_card.dart';
import 'package:orca_frontend/shared/widgets/admin_logout_button.dart';

class AdminUsersPage extends StatefulWidget {
  const AdminUsersPage({super.key, this.onLogout});

  final VoidCallback? onLogout;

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
  Set<String> _currentUserIds = {};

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
    _loadCurrentUserAndUsers();
  }

  Future<void> _loadCurrentUserAndUsers() async {
    final session = await SessionService().restoreSession();
    if (!mounted) return;
    final user = session.user ?? {};
    setState(() {
      _currentUserIds = {
        user['id']?.toString() ?? '',
        user['user_id']?.toString() ?? '',
      }..remove('');
    });
    await load(reset: true);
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
        identityType: user['identity_type']?.toString(),
        identityNumberMasked: user['identity_number_masked']?.toString(),
      );
      await _controller.changeRole(userObj, role);
      if (!mounted) return;
      final index =
          _controller.users.indexWhere((u) => _controller.userIdOf(u) == id);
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
            identityType: existing.identityType,
            identityNumberMasked: existing.identityNumberMasked,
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
        identityType: user['identity_type']?.toString(),
        identityNumberMasked: user['identity_number_masked']?.toString(),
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
    watchAppLanguage(context);
    final filtered = _controller.filtered;

    return Scaffold(
      backgroundColor: orcaBlack,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => load(reset: true),
          color: orcaRed,
          backgroundColor: orcaCard,
          child: CustomScrollView(
            slivers: [
              // ── Header ─────────────────────────────────────────────
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(22, 22, 22, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tr('Watumiaji', 'Users'),
                              style: TextStyle(
                                color: orcaText,
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              tr('Simamia majukumu na akaunti',
                                  'Manage roles and accounts'),
                              style: TextStyle(color: orcaMuted, fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                      GestureDetector(
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const AdminSearchResults(query: ''),
                          ),
                        ),
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: orcaCard,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: kDarkBorder, width: 0.8),
                          ),
                          child: Icon(Icons.search_rounded,
                              color: orcaMuted, size: 22),
                        ),
                      ),
                      if (widget.onLogout != null)
                        AdminLogoutButton(onPressed: widget.onLogout!),
                    ],
                  ),
                ),
              ),

              // ── Filter Field ────────────────────────────────────────
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(22, 16, 22, 4),
                  child: TextField(
                    onChanged: (value) {
                      _controller.setFilter(value);
                      setState(() => filter = value);
                    },
                    style: TextStyle(color: orcaText),
                    decoration: InputDecoration(
                      hintText: tr('Chuja watumiaji...', 'Filter users...'),
                      prefixIcon:
                          Icon(Icons.filter_list_rounded, color: orcaMuted),
                    ),
                  ),
                ),
              ),

              const SliverToBoxAdapter(child: SizedBox(height: 10)),

              if (_controller.error != null)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(22, 0, 22, 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            readableError(_controller.error!),
                            style: const TextStyle(color: Color(0xFFFF6B6B)),
                          ),
                        ),
                        TextButton(
                          onPressed: loading ? null : () => load(reset: true),
                          child: Text(tr('Jaribu tena', 'Retry')),
                        ),
                      ],
                    ),
                  ),
                ),

              // ── User count pill ─────────────────────────────────────
              if (!loading)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(22, 0, 22, 8),
                    child: Text(
                      tr(
                        'Watumiaji ${_controller.users.length} wamepakiwa',
                        '${_controller.users.length} user(s) loaded',
                      ),
                      style: TextStyle(color: orcaMuted, fontSize: 12),
                    ),
                  ),
                ),

              // ── List ────────────────────────────────────────────────
              if (loading)
                const SliverFillRemaining(
                  child: Center(
                    child: CircularProgressIndicator(color: orcaRed),
                  ),
                )
              else if (filtered.isEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 22),
                    child: OrcaCard(
                      color: orcaCard,
                      child: Center(
                        child: Text(
                          tr('Hakuna mtumiaji.', 'No users found.'),
                          style: TextStyle(color: orcaMuted),
                        ),
                      ),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 22),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final user = filtered[index];
                        final id = _controller.userIdOf(user);
                        final name =
                            user.fullName?.toString() ?? tr('Mtumiaji', 'User');
                        final role = _controller.roleOf(user);
                        final isCurrentUser = id.isEmpty ||
                            _currentUserIds.contains(id) ||
                            _currentUserIds.contains(user.userId ?? '');
                        final isSuperAdmin = role == 'super_admin';
                        final isBusy = busyUserIds.contains(id);
                        final protected = isCurrentUser || isSuperAdmin;
                        final initial =
                            name.isNotEmpty ? name[0].toUpperCase() : 'U';

                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: orcaCard,
                              borderRadius: BorderRadius.circular(20),
                              border:
                                  Border.all(color: kDarkBorder, width: 0.8),
                            ),
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    // Avatar
                                    Container(
                                      width: 44,
                                      height: 44,
                                      decoration: BoxDecoration(
                                        gradient: const LinearGradient(
                                          colors: [orcaGradStart, orcaGradEnd],
                                          begin: Alignment.topLeft,
                                          end: Alignment.bottomRight,
                                        ),
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                      child: Center(
                                        child: Text(
                                          initial,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w800,
                                            fontSize: 18,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            name,
                                            style: TextStyle(
                                              color: orcaText,
                                              fontWeight: FontWeight.w700,
                                              fontSize: 15,
                                            ),
                                          ),
                                          Text(
                                            '${user.phone ?? '-'} • ${user.email ?? '-'}',
                                            style: TextStyle(
                                              color: orcaMuted,
                                              fontSize: 12,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          Text(
                                            user.identityNumberMasked == null ||
                                                    user.identityNumberMasked!
                                                        .isEmpty
                                                ? tr(
                                                    'Kitambulisho hakijasajiliwa',
                                                    'No identity registered',
                                                  )
                                                : '${user.identityType?.toUpperCase() ?? tr('Kitambulisho', 'ID')} • ${user.identityNumberMasked}',
                                            style: TextStyle(
                                              color: orcaMuted,
                                              fontSize: 11,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          if (isCurrentUser)
                                            const Text(
                                              'You',
                                              style: TextStyle(
                                                color: orcaRed,
                                                fontSize: 11,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                    // Actions
                                    if (isBusy)
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          _iconBtn(
                                            Icons.badge_outlined,
                                            () => Navigator.push(
                                              context,
                                              MaterialPageRoute(
                                                builder: (_) =>
                                                    AdminUserDetailsPage(
                                                        user: user.toMap()),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(
                                            width: 20,
                                            height: 20,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: orcaRed,
                                            ),
                                          ),
                                        ],
                                      )
                                    else
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          _iconBtn(
                                            Icons.badge_outlined,
                                            () => Navigator.push(
                                              context,
                                              MaterialPageRoute(
                                                builder: (_) =>
                                                    AdminUserDetailsPage(
                                                        user: user.toMap()),
                                              ),
                                            ),
                                          ),
                                          _iconBtn(
                                            Icons.delete_outline_rounded,
                                            protected
                                                ? null
                                                : () =>
                                                    deleteUser(user.toMap()),
                                            color: protected
                                                ? orcaMuted.withValues(
                                                    alpha: 0.3)
                                                : const Color(0xFFFF6B6B),
                                          ),
                                        ],
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Container(
                                  height: 0.8,
                                  color: kDarkBorder,
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Icon(Icons.admin_panel_settings_outlined,
                                        color: orcaMuted, size: 16),
                                    const SizedBox(width: 6),
                                    Text(
                                      tr('Jukumu', 'Role'),
                                      style: TextStyle(
                                          color: orcaMuted, fontSize: 13),
                                    ),
                                    const Spacer(),
                                    if (isSuperAdmin)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 12, vertical: 5),
                                        decoration: BoxDecoration(
                                          color:
                                              orcaRed.withValues(alpha: 0.15),
                                          borderRadius:
                                              BorderRadius.circular(20),
                                        ),
                                        child: Text(
                                          tr('Msimamizi mkuu', 'Super admin'),
                                          style: const TextStyle(
                                            color: orcaRed,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      )
                                    else
                                      Theme(
                                        data: Theme.of(context).copyWith(
                                          canvasColor: orcaCardAlt,
                                        ),
                                        child: DropdownButton<String>(
                                          value: role == 'admin'
                                              ? 'admin'
                                              : 'customer',
                                          underline: const SizedBox(),
                                          style: TextStyle(
                                              color: orcaText, fontSize: 13),
                                          dropdownColor: orcaCardAlt,
                                          items: [
                                            DropdownMenuItem(
                                              value: 'customer',
                                              child:
                                                  Text(tr('Mtumiaji', 'User')),
                                            ),
                                            DropdownMenuItem(
                                              value: 'admin',
                                              child: Text(
                                                  tr('Msimamizi', 'Admin')),
                                            ),
                                          ],
                                          onChanged: protected || isBusy
                                              ? null
                                              : (value) => changeRole(
                                                  user.toMap(), value),
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                      childCount: filtered.length,
                    ),
                  ),
                ),

              // ── Load more ─────────────────────────────────────────
              if (!loading && hasMore)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(22, 8, 22, 0),
                    child: OutlinedButton.icon(
                      onPressed: moreLoading ? null : () => load(),
                      icon: moreLoading
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: orcaRed,
                              ),
                            )
                          : const Icon(Icons.expand_more_rounded,
                              color: orcaRed),
                      label: Text(
                        moreLoading
                            ? tr('Inapakia...', 'Loading...')
                            : tr('Ona zaidi', 'See more'),
                        style: const TextStyle(color: orcaRed),
                      ),
                    ),
                  ),
                ),

              const SliverToBoxAdapter(child: SizedBox(height: 32)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _iconBtn(IconData icon, VoidCallback? onTap, {Color color = orcaRed}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(left: 6),
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: color, size: 18),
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
          backgroundColor: orcaCardAlt,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(title,
              style: TextStyle(color: orcaText, fontWeight: FontWeight.w700)),
          content: Text(message,
              style: TextStyle(color: orcaMutedLight, height: 1.5)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(tr('GHAIRI', 'CANCEL'),
                  style: TextStyle(color: orcaMuted)),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(tr('FUTA', 'DELETE'),
                  style: const TextStyle(
                      color: Color(0xFFFF6B6B), fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ) ??
      false;
}
