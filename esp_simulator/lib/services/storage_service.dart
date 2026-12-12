import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_settings.dart';
import '../models/esp_device.dart';

/// Persistance locale. NB : les tokens sont stockes en clair dans
/// shared_preferences (acceptable pour un simulateur). Pour une vraie app,
/// utilisez flutter_secure_storage.
class StorageService {
  static const _devicesKey = 'devices_v1';
  static const _settingsKey = 'settings_v1';

  Future<List<EspDevice>> loadDevices() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(_devicesKey);
    if (raw == null) return [];
    try {
      final list = jsonDecode(raw) as List;
      return list
          .map((e) => EspDevice.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveDevices(List<EspDevice> devices) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(
        _devicesKey, jsonEncode(devices.map((d) => d.toJson()).toList()));
  }

  Future<AppSettings> loadSettings() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(_settingsKey);
    if (raw == null) return AppSettings();
    try {
      return AppSettings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return AppSettings();
    }
  }

  Future<void> saveSettings(AppSettings s) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_settingsKey, jsonEncode(s.toJson()));
  }
}
