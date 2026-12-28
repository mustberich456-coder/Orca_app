/// ORCA Financing - Admin User Details Screen
library orca_frontend.features.customers.screens.admin_user_details;

import 'package:material_ui/material_ui.dart';
import 'package:orca_frontend/core/constants/app_constants.dart';
import 'package:orca_frontend/core/localization/language_notifier.dart';
import 'package:orca_frontend/core/localization/language_scope.dart';
import 'package:orca_frontend/core/network/api_client.dart';
import 'package:orca_frontend/core/utils/helpers.dart';
import 'package:orca_frontend/shared/services/api_service.dart';
import 'package:orca_frontend/shared/services/session_service.dart';
import 'package:orca_frontend/shared/widgets/orca_card.dart';
import 'package:orca_frontend/shared/widgets/section_title.dart';

/// Admin user details screen showing identity and linked devices.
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
    _loadIdentity();
    _loadLinkedDevices();
  }

  final userId = 'placeholder'; // set in init

  void _loadIdentity() {
    final uid = (widget.user['id'] ?? widget.user['user_id'] ?? '').toString();
    _loadIdentityWithId(uid);
  }

  Future<void> _loadIdentityWithId(String uid, {bool reveal = false}) async {
    setState(() {
      loadingIdentity = true;
      identityError = null;
    });

    try {
      if (uid.isEmpty) {
        throw Exception('Customer ID is missing.');
      }
      final apiService = ApiService(
        client: ApiClient(token: null, onUnauthorized: () {}),
        session: SessionService(),
      );
      final result = await apiService.getAdminIdentityDocument(
        uid,
        reveal: reveal,
      );

      if (!mounted) return;

      if (result == null) {
        setState(() {
          identityDocument = null;
          revealIdentity = false;
        });
        return;
      }

      setState(() {
        identityDocument = {
          'identity_type': result.identityType,
          'identity_number': result.identityNumber,
          'identity_number_masked': result.identityNumberMasked,
        };
        revealIdentity = reveal;
      });
    } catch (error) {
      if (!mounted) return;
      final message = readableError(error);
      if (message.toLowerCase().contains('identity document not found')) {
        identityDocument = null;
        identityError = null;
      } else {
        identityDocument = null;
        identityError = message;
      }
      revealIdentity = false;
    } finally {
      if (mounted) {
        setState(() => loadingIdentity = false);
      }
    }
  }

  Future<void> _loadLinkedDevices() async {
    setState(() {
      loadingDevices = true;
      devicesError = null;
    });

    try {
      final apiService = ApiService(
        client: ApiClient(token: null, onUnauthorized: () {}),
        session: SessionService(),
      );
      final allDevices = await apiService.getAdminDevices();
      if (!mounted) return;
      setState(() {
        linkedDevices =
            allDevices.map((d) => d.toMap()).where(_belongsToUser).toList();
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
    final devicePhone = _digits(device['phone'] ?? device['customer_phone']);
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
              style: TextStyle(color: orcaMuted),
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
        actions: const [],
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          SectionTitle(
            fullName,
            subtitle: tr(
              'Account and registered identity details.',
              'Account and registered identity details.',
            ),
          ),
          const SizedBox(height: 16),
          OrcaCard(
            child: Column(
              children: [
                _detailRow(
                  tr('Full name', 'Full name'),
                  widget.user['full_name']?.toString() ?? '',
                ),
                const Divider(height: 1),
                _detailRow(
                  tr('Username', 'Username'),
                  username,
                ),
                const Divider(height: 1),
                _detailRow(
                  tr('Phone number', 'Phone number'),
                  widget.user['phone']?.toString() ?? '',
                ),
                const Divider(height: 1),
                _detailRow(
                  tr('Email', 'Email'),
                  widget.user['email']?.toString() ?? '',
                ),
                const Divider(height: 1),
                _detailRow(
                  tr('Role', 'Role'),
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
                  tr('Account ID', 'Account ID'),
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
                  tr('Identity document', 'Identity document'),
                  subtitle: tr(
                    'Identity information securely stored on the server.',
                    'Identity information securely stored on the server.',
                  ),
                ),
              ),
              if (identityDocument != null)
                IconButton(
                  tooltip: revealIdentity
                      ? tr('Hide number', 'Hide number')
                      : tr('Reveal number', 'Reveal number'),
                  onPressed: loadingIdentity
                      ? null
                      : () {
                          final uid = (widget.user['id'] ??
                                  widget.user['user_id'] ??
                                  '')
                              .toString();
                          _loadIdentityWithId(uid, reveal: !revealIdentity);
                        },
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
                    onPressed: () {
                      final uid =
                          (widget.user['id'] ?? widget.user['user_id'] ?? '')
                              .toString();
                      _loadIdentityWithId(uid);
                    },
                    icon: const Icon(Icons.refresh),
                    label: Text(tr('Try again', 'Try again')),
                  ),
                ],
              ),
            )
          else if (identityDocument == null)
            OrcaCard(
              child: Text(
                tr(
                  'No identity document has been registered.',
                  'No identity document has been registered.',
                ),
              ),
            )
          else
            OrcaCard(
              child: Column(
                children: [
                  _detailRow(
                    tr('Identity type', 'Identity type'),
                    identityDocument!['identity_type']?.toString() == 'nida'
                        ? 'NIDA'
                        : 'Voter ID',
                  ),
                  const Divider(height: 1),
                  _detailRow(
                    tr('Identity number', 'Identity number'),
                    (revealIdentity
                                ? identityDocument!['identity_number']
                                    ?.toString()
                                : identityDocument!['identity_number_masked']
                                    ?.toString())
                            ?.toString() ??
                        '',
                  ),
                ],
              ),
            ),
          const SizedBox(height: 20),
          SectionTitle(tr('Registered devices', 'Registered devices')),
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
                    onPressed: _loadLinkedDevices,
                    icon: const Icon(Icons.refresh),
                    label: Text(tr('Try again', 'Try again')),
                  ),
                ],
              ),
            )
          else if (linkedDevices.isEmpty)
            OrcaCard(
              child: Text(
                tr(
                  'No devices are linked to this account.',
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
                        device['device_label']?.toString() ?? tr('PC', 'PC'),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 5),
                      _detailRow(
                        tr('Device ID', 'Device ID'),
                        (device['public_code'] ?? device['pc_id'] ?? '')
                            .toString(),
                      ),
                      _detailRow(
                        tr('Platform', 'Platform'),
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
