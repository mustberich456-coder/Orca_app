/// ORCA Financing - Devices Controller (Admin Devices)
library orca_frontend.features.devices.controllers.devices_controller;

import 'package:flutter/foundation.dart';
import 'package:orca_frontend/shared/models/shared_models.dart';
import 'package:orca_frontend/shared/services/api_service.dart';

/// Controller for admin devices management.
class DevicesController extends ChangeNotifier {
  DevicesController({required this.apiService});

  final ApiService apiService;

  List<Device> _devices = [];
  final Set<String> _deletingDeviceIds = {};
  bool _loading = true;
  String _filter = '';
  String? _error;

  bool get loading => _loading;
  String? get error => _error;
  List<Device> get devices => _devices;
  Set<String> get deletingDeviceIds => _deletingDeviceIds;

  String deviceIdOf(Device device) =>
      (device.id ?? device.deviceId ?? device.pcId ?? '').toString();

  Future<void> load() async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      _devices = await apiService.getAdminDevices();
    } catch (e) {
      _error = e.toString();
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  void setFilter(String value) {
    _filter = value;
    notifyListeners();
  }

  List<Device> get filtered {
    final f = _filter.toLowerCase();
    return _devices.where((device) {
      final combined = '${device.deviceLabel ?? ''} ${device.publicCode ?? ''} '
          '${device.platform ?? ''} ${device.status ?? ''} '
          '${device.customerPhone ?? ''}'.toLowerCase();
      return combined.contains(f);
    }).toList();
  }

  int get activeCount {
    return _devices.where((d) => d.isActive).length;
  }

  Future<void> deleteDevice(Device device) async {
    final id = deviceIdOf(device);
    if (id.isEmpty || _deletingDeviceIds.contains(id)) return;

    _deletingDeviceIds.add(id);
    notifyListeners();
    try {
      await apiService.deleteAdminDevice(id);
      _devices.removeWhere((d) => deviceIdOf(d) == id);
    } catch (e) {
      _error = e.toString();
    } finally {
      _deletingDeviceIds.remove(id);
      notifyListeners();
    }
  }

  @override
  void dispose() {
    super.dispose();
  }
}
