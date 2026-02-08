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
          .insert(device.toJson(forCreate: true))
          .select()
          .single();

      return DeviceModel.fromJson(response);
    } catch (e) {
      print('Error creating device: $e');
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
          .eq('status', DeviceStatus.available.name);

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

  /// Get devices allocated to a specific department
  /// Returns devices that have active allocations in the department
  Future<List<DeviceModel>> getDevicesByDepartment(String department) async {
    try {
      final response = await _supabase
          .rpc('get_department_devices', params: {'dept_name': department});

      if (response == null) return [];
      
      // Transform the response to DeviceModel format
      return (response as List).map((json) {
        return DeviceModel(
          id: json['device_id'] as String,
          deviceId: '', // Will be populated from devices table if needed
          modelType: json['model_type'] as String,
          totalQuantity: json['total_quantity'] as int,
          availableQuantity: json['total_quantity'] - json['allocated_quantity'],
          minStockLevel: 0, // Default values
          status: DeviceStatus.available,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );
      }).toList();
    } catch (e) {
      throw Exception('Failed to fetch devices by department: $e');
    }
  }

  /// Get devices with date range filtering for historical reports
  Future<List<DeviceModel>> getDevicesWithDateRange({
    DateTime? startDate,
    DateTime? endDate,
    String? department,
  }) async {
    try {
      var query = _supabase.from('devices').select();

      if (startDate != null) {
        query = query.gte('created_at', startDate.toIso8601String());
      }
      if (endDate != null) {
        query = query.lte('created_at', endDate.toIso8601String());
      }

      final response = await query.order('created_at', ascending: false);

      return (response as List)
          .map((json) => DeviceModel.fromJson(json))
          .toList();
    } catch (e) {
      throw Exception('Failed to fetch devices with date range: $e');
    }
  }

  /// Update device status with notes and optional photo
  /// Creates an audit log entry automatically via database trigger
  Future<DeviceModel> updateDeviceStatus({
    required String deviceId,
    required DeviceStatus newStatus,
    required String notes,
    String? photoUrl,
  }) async {
    try {
      // Update the device status
      final response = await _supabase
          .from('devices')
          .update({
            'status': newStatus.name,
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', deviceId)
          .select()
          .single();

      // Create audit log entry manually
      await _supabase.from('audit_log').insert({
        'user_id': _supabase.auth.currentUser?.id,
        'action': 'device_status_update',
        'entity_type': 'device',
        'entity_id': deviceId,
        'details': {
          'new_status': newStatus.name,
          'notes': notes,
          if (photoUrl != null) 'photo_url': photoUrl,
        },
      });

      return DeviceModel.fromJson(response);
    } catch (e) {
      throw Exception('Failed to update device status: $e');
    }
  }
}
