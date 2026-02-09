import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/device_allocation_model.dart';
import '../services/supabase_service.dart';

/// Remote data source for device allocations using Supabase
class DeviceAllocationRemoteDataSource {
  final SupabaseClient _supabase;

  DeviceAllocationRemoteDataSource([SupabaseClient? supabase])
      : _supabase = supabase ?? SupabaseService.client;

  /// Get all allocations
  Future<List<DeviceAllocationModel>> getAllocations() async {
    try {
      final response = await _supabase
          .from('device_allocations')
          .select()
          .order('allocated_at', ascending: false);

      return (response as List)
          .map((json) => DeviceAllocationModel.fromJson(json))
          .toList();
    } catch (e) {
      throw Exception('Failed to fetch allocations: $e');
    }
  }

  /// Get active allocations (not returned)
  Future<List<DeviceAllocationModel>> getActiveAllocations() async {
    try {
      final response = await _supabase
          .from('device_allocations')
          .select()
          .eq('status', 'active')
          .isFilter('returned_at', null)
          .order('allocated_at', ascending: false);

      return (response as List)
          .map((json) => DeviceAllocationModel.fromJson(json))
          .toList();
    } catch (e) {
      throw Exception('Failed to fetch active allocations: $e');
    }
  }

  /// Get allocations for a specific user
  Future<List<DeviceAllocationModel>> getUserAllocations(String userId) async {
    try {
      final response = await _supabase
          .rpc('get_user_allocated_devices', params: {'user_uuid': userId});

      if (response == null) return [];

      return (response as List).map((json) {
        return DeviceAllocationModel(
          id: json['allocation_id'] as String,
          deviceId: json['device_id'] as String,
          userId: userId,
          quantity: json['quantity'] as int,
          departmentId: json['department_id'] as String?,
          status: 'active',
          allocatedBy: json['allocated_by'] as String?,
          allocatedAt: DateTime.parse(json['allocated_at'] as String),
          returnedAt: null,
          notes: json['notes'] as String?,
          createdAt: DateTime.parse(json['allocated_at'] as String),
          updatedAt: DateTime.parse(json['allocated_at'] as String),
        );
      }).toList();
    } catch (e) {
      throw Exception('Failed to fetch user allocations: $e');
    }
  }

  /// Get allocations for a specific department
  Future<List<DeviceAllocationModel>> getDepartmentAllocations(
    String departmentId, {
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      var query = _supabase
          .from('device_allocations')
          .select()
          .eq('department_id', departmentId);

      if (startDate != null) {
        query = query.gte('allocated_at', startDate.toIso8601String());
      }
      if (endDate != null) {
        // Include allocations that were active during the date range
        query = query.or(
          'returned_at.is.null,returned_at.gte.${endDate.toIso8601String()}',
        );
      }

      final response = await query.order('allocated_at', ascending: false);

      return (response as List)
          .map((json) => DeviceAllocationModel.fromJson(json))
          .toList();
    } catch (e) {
      throw Exception('Failed to fetch department allocations: $e');
    }
  }

  /// Get allocations for a specific device
  Future<List<DeviceAllocationModel>> getDeviceAllocations(
    String deviceId,
  ) async {
    try {
      final response = await _supabase
          .from('device_allocations')
          .select()
          .eq('device_id', deviceId)
          .order('allocated_at', ascending: false);

      return (response as List)
          .map((json) => DeviceAllocationModel.fromJson(json))
          .toList();
    } catch (e) {
      throw Exception('Failed to fetch device allocations: $e');
    }
  }

  /// Create new allocation
  Future<DeviceAllocationModel> createAllocation(
    DeviceAllocationModel allocation,
  ) async {
    try {
      final response = await _supabase
          .from('device_allocations')
          .insert(allocation.toJson(forCreate: true))
          .select()
          .single();

      return DeviceAllocationModel.fromJson(response);
    } catch (e) {
      throw Exception('Failed to create allocation: $e');
    }
  }

  /// Update allocation (typically to mark as returned)
  Future<DeviceAllocationModel> updateAllocation(
    DeviceAllocationModel allocation,
  ) async {
    try {
      final response = await _supabase
          .from('device_allocations')
          .update(allocation.toJson())
          .eq('id', allocation.id)
          .select()
          .single();

      return DeviceAllocationModel.fromJson(response);
    } catch (e) {
      throw Exception('Failed to update allocation: $e');
    }
  }

  /// Mark allocation as returned
  Future<DeviceAllocationModel> markAsReturned(
    String allocationId, {
    String? notes,
  }) async {
    try {
      final updateData = {
        'status': 'returned',
        'returned_at': DateTime.now().toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
      };

      if (notes != null) {
        updateData['notes'] = notes;
      }

      final response = await _supabase
          .from('device_allocations')
          .update(updateData)
          .eq('id', allocationId)
          .select()
          .single();

      return DeviceAllocationModel.fromJson(response);
    } catch (e) {
      throw Exception('Failed to mark allocation as returned: $e');
    }
  }

  /// Delete allocation (soft delete by marking as cancelled)
  Future<void> deleteAllocation(String id) async {
    try {
      await _supabase.from('device_allocations').update({
        'status': 'cancelled',
        'returned_at': DateTime.now().toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', id);
    } catch (e) {
      throw Exception('Failed to delete allocation: $e');
    }
  }

  /// Get allocation history with date range for reports
  Future<List<DeviceAllocationModel>> getAllocationHistory({
    DateTime? startDate,
    DateTime? endDate,
    String? departmentId,
    String? userId,
  }) async {
    try {
      var query = _supabase.from('device_allocations').select();

      if (startDate != null) {
        query = query.gte('allocated_at', startDate.toIso8601String());
      }
      if (endDate != null) {
        query = query.lte('allocated_at', endDate.toIso8601String());
      }
      if (departmentId != null) {
        query = query.eq('department_id', departmentId);
      }
      if (userId != null) {
        query = query.eq('user_id', userId);
      }

      final response = await query.order('allocated_at', ascending: false);

      return (response as List)
          .map((json) => DeviceAllocationModel.fromJson(json))
          .toList();
    } catch (e) {
      throw Exception('Failed to fetch allocation history: $e');
    }
  }
}
