import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/enums/device_status.dart';
import '../models/device_model.dart';
import '../services/supabase_service.dart';

/// Remote data source for devices using Supabase
class DeviceRemoteDataSource {
  final SupabaseClient _supabase;

  DeviceRemoteDataSource([SupabaseClient? supabase])
      : _supabase = supabase ?? SupabaseService.client;

  /// Get all devices
  Future<List<DeviceModel>> getDevices() async {
    try {
      final response = await _supabase
          .from('devices')
          .select()
          .order('created_at', ascending: false);

      return (response as List)
          .map((json) => DeviceModel.fromJson(json))
          .toList();
    } catch (e) {
      throw Exception('Failed to fetch devices: $e');
    }
  }

  /// Get device by ID
  Future<DeviceModel> getDeviceById(String id) async {
    try {
      final response = await _supabase
          .from('devices')
          .select()
          .eq('id', id)
          .single();

      return DeviceModel.fromJson(response);
    } catch (e) {
      throw Exception('Failed to fetch device: $e');
    }
  }

  /// Search devices by query
  Future<List<DeviceModel>> searchDevices(String query) async {
    try {
      final response = await _supabase
          .from('devices')
          .select()
          .or('model_type.ilike.%$query%,device_id.ilike.%$query%,manufacturer.ilike.%$query%')
          .order('created_at', ascending: false);

      return (response as List)
          .map((json) => DeviceModel.fromJson(json))
          .toList();
    } catch (e) {
      throw Exception('Failed to search devices: $e');
    }
  }

  /// Create new device
  Future<DeviceModel> createDevice(DeviceModel device) async {
    try {
      final response = await _supabase
          .from('devices')
          .insert(device.toJson())
          .select()
          .single();

      return DeviceModel.fromJson(response);
    } catch (e) {
      throw Exception('Failed to create device: $e');
    }
  }

  /// Update device
  Future<DeviceModel> updateDevice(DeviceModel device) async {
    try {
      final response = await _supabase
          .from('devices')
          .update(device.toJson())
          .eq('id', device.id)
          .select()
          .single();

      return DeviceModel.fromJson(response);
    } catch (e) {
      throw Exception('Failed to update device: $e');
    }
  }

  /// Delete device
  Future<void> deleteDevice(String id) async {
    try {
      await _supabase.from('devices').delete().eq('id', id);
    } catch (e) {
      throw Exception('Failed to delete device: $e');
    }
  }

  /// Get devices with low stock
  Future<List<DeviceModel>> getLowStockDevices() async {
    try {
      final response = await _supabase
          .from('devices')
          .select()
          .lte('available_quantity', 'min_stock_level')
          .eq('status', DeviceStatus.active.name);

      return (response as List)
          .map((json) => DeviceModel.fromJson(json))
          .toList();
    } catch (e) {
      throw Exception('Failed to fetch low stock devices: $e');
    }
  }

  /// Get devices by status
  Future<List<DeviceModel>> getDevicesByStatus(String status) async {
    try {
      final response = await _supabase
          .from('devices')
          .select()
          .eq('status', status)
          .order('created_at', ascending: false);

      return (response as List)
          .map((json) => DeviceModel.fromJson(json))
          .toList();
    } catch (e) {
      throw Exception('Failed to fetch devices by status: $e');
    }
  }
}
