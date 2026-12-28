/// ORCA Financing - Admin Devices Screen
library orca_frontend.features.devices.screens.admin_devices;

import 'package:material_ui/material_ui.dart';
import 'package:orca_frontend/core/constants/app_constants.dart';
import 'package:orca_frontend/core/localization/language_notifier.dart';
import 'package:orca_frontend/core/localization/language_scope.dart';
import 'package:orca_frontend/core/network/api_client.dart';
import 'package:orca_frontend/core/utils/helpers.dart';
import 'package:orca_frontend/features/devices/controllers/devices_controller.dart';
import 'package:orca_frontend/features/search/screens/admin_search_results.dart';
import 'package:orca_frontend/shared/models/shared_models.dart';
import 'package:orca_frontend/shared/services/api_service.dart';
import 'package:orca_frontend/shared/services/session_service.dart';
import 'package:orca_frontend/shared/widgets/admin_search_bar.dart';
import 'package:orca_frontend/shared/widgets/admin_mini_stat.dart';
import 'package:orca_frontend/shared/widgets/admin_logout_button.dart';
import 'package:orca_frontend/shared/widgets/orca_card.dart';
import 'package:orca_frontend/shared/widgets/section_title.dart';
import 'package:orca_frontend/shared/widgets/status_pill.dart';

/// Admin devices management screen.
class AdminDevicesPage extends StatefulWidget {
  const AdminDevicesPage({super.key, this.onLogout});

  final VoidCallback? onLogout;

  @override
  State<AdminDevicesPage> createState() => _AdminDevicesPageState();
}

class _AdminDevicesPageState extends State<AdminDevicesPage> {
  late final DevicesController _controller;
  final Set<String> deletingDeviceIds = {};
  bool loading = true;
  String filter = '';

  String _deviceId(Map<String, dynamic> device) =>
      (device['id'] ?? device['device_id'] ?? device['pc_id'] ?? '').toString();

  @override
  void initState() {
    super.initState();
    _controller = DevicesController(
      apiService: ApiService(
        client: ApiClient(token: null, onUnauthorized: () {}),
        session: SessionService(),
      ),
    );
    _controller.load().then((_) {
      if (!mounted) return;
      setState(() => loading = _controller.loading);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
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
      final deviceObj = Device(
        id: device['id']?.toString(),
        deviceId: device['device_id']?.toString(),
        pcId: device['pc_id']?.toString(),
        publicCode: device['public_code']?.toString(),
        deviceLabel: device['device_label']?.toString(),
        platform: device['platform']?.toString(),
        status: device['status']?.toString(),
        customerPhone: device['customer_phone']?.toString(),
        customerId: device['customer_id']?.toString(),
        userId: device['user_id']?.toString(),
      );
      await _controller.deleteDevice(deviceObj);
      if (!mounted) return;
      showMessage(context, tr('Kifaa kimefutwa.', 'Device deleted.'));
    } catch (error) {
      if (mounted) showMessage(context, readableError(error));
    } finally {
      if (mounted) setState(() => deletingDeviceIds.remove(id));
    }
  }

  @override
  Widget build(BuildContext context) {
    watchAppLanguage(context);
    final filtered = _controller.filtered;
    final active = _controller.activeCount;

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: () async {
          await _controller.load();
          if (!mounted) return;
          setState(() => loading = _controller.loading);
        },
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            Row(
              children: [
                Expanded(
                  child: AdminSearchBar(
                    onSearch: (query) => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => AdminSearchResults(query: query),
                      ),
                    ),
                  ),
                ),
                if (widget.onLogout != null)
                  AdminLogoutButton(onPressed: widget.onLogout!),
              ],
            ),
            const SizedBox(height: 18),
            SectionTitle(
              tr('Vifaa vyote', 'All Devices'),
              subtitle: tr(
                'Review and delete registered devices.',
                'Review and delete registered devices.',
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: AdminMiniStat(
                    title: tr('Vifaa', 'Devices'),
                    value: _controller.devices.length,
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
              onChanged: (value) {
                _controller.setFilter(value);
                setState(() => filter = value);
              },
              decoration: InputDecoration(
                hintText: tr('Tafuta vifaa', 'Search devices'),
                prefixIcon: const Icon(Icons.search),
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
              ...filtered.map((device) {
                final id = _controller.deviceIdOf(device);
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
                                device.deviceLabel?.toString() ?? 'PC',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                'ID: ${device.publicCode ?? device.pcId ?? '-'}',
                                style: TextStyle(
                                  color: orcaMuted,
                                  fontSize: 12,
                                ),
                              ),
                              Text(
                                '${tr('Mteja', 'Customer')}: ${device.customerPhone ?? '-'}',
                                style: TextStyle(
                                  color: orcaMuted,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                        StatusPill(device.status?.toString() ?? 'unknown'),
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
                            onPressed: id.isEmpty
                                ? null
                                : () => deleteDevice(device.toMap()),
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
                  style: const TextStyle(color: Colors.redAccent)),
            ),
          ],
        ),
      ) ??
      false;
}
