import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/device_model.dart';

/// Local data source for devices using SharedPreferences
class DeviceLocalDataSource {
  static const String _devicesKey = 'cached_devices';
  static const String _timestampKey = 'devices_cache_timestamp';
  static const Duration _cacheExpiration = Duration(hours: 24);

  final SharedPreferences _prefs;

  DeviceLocalDataSource(this._prefs);

  /// Get cached devices
  Future<List<DeviceModel>> getCachedDevices() async {
    try {
      // Check if cache is expired
      final timestamp = _prefs.getString(_timestampKey);
      if (timestamp != null) {
        final cacheTime = DateTime.parse(timestamp);
        if (DateTime.now().difference(cacheTime) > _cacheExpiration) {
          // Cache expired, clear it
          await clearCache();
          return [];
        }
      }

      final devicesJson = _prefs.getString(_devicesKey);
      if (devicesJson == null) return [];

      final List<dynamic> decoded = jsonDecode(devicesJson);
      return decoded.map((json) => DeviceModel.fromJson(json)).toList();
    } catch (e) {
      throw Exception('Failed to get cached devices: $e');
    }
  }

  /// Cache devices
  Future<void> cacheDevices(List<DeviceModel> devices) async {
    try {
      final devicesJson = jsonEncode(
        devices.map((device) => device.toJson()).toList(),
      );

      await _prefs.setString(_devicesKey, devicesJson);
      await _prefs.setString(_timestampKey, DateTime.now().toIso8601String());
    } catch (e) {
      throw Exception('Failed to cache devices: $e');
    }
  }

  /// Clear cache
  Future<void> clearCache() async {
    await _prefs.remove(_devicesKey);
    await _prefs.remove(_timestampKey);
  }

  /// Check if cache exists and is valid
  Future<bool> hasCachedDevices() async {
    final devicesJson = _prefs.getString(_devicesKey);
    if (devicesJson == null) return false;

    final timestamp = _prefs.getString(_timestampKey);
    if (timestamp == null) return false;

    final cacheTime = DateTime.parse(timestamp);
    return DateTime.now().difference(cacheTime) < _cacheExpiration;
  }
}
