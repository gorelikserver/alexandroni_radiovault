import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/entities/department.dart';
import '../models/department_model.dart';
import '../services/supabase_service.dart';

/// Remote data source for departments using Supabase
class DepartmentRemoteDataSource {
  final SupabaseClient _supabase;

  DepartmentRemoteDataSource([SupabaseClient? supabase])
      : _supabase = supabase ?? SupabaseService.client;

  /// Get all departments
  Future<List<Department>> getDepartments() async {
    try {
      final response = await _supabase
          .from('departments')
          .select()
          .order('created_at', ascending: false);

      return (response as List)
          .map((json) => DepartmentModel.fromJson(json))
          .toList();
    } catch (e) {
      throw Exception('Failed to fetch departments: $e');
    }
  }

  /// Get department by ID
  Future<Department> getDepartmentById(String id) async {
    try {
      final response =
          await _supabase.from('departments').select().eq('id', id).single();

      return DepartmentModel.fromJson(response);
    } catch (e) {
      throw Exception('Failed to fetch department: $e');
    }
  }

  /// Create department
  Future<Department> createDepartment(Department department) async {
    try {
      final model = DepartmentModel.fromEntity(department);
      final json = model.toJson();
      // Remove id field for insert - let database generate it
      json.remove('id');

      final response =
          await _supabase.from('departments').insert(json).select().single();

      return DepartmentModel.fromJson(response);
    } catch (e) {
      throw Exception('Failed to create department: $e');
    }
  }

  /// Update department
  Future<Department> updateDepartment(Department department) async {
    try {
      final model = DepartmentModel.fromEntity(department);
      final response = await _supabase
          .from('departments')
          .update(model.toJson())
          .eq('id', department.id)
          .select()
          .single();

      return DepartmentModel.fromJson(response);
    } catch (e) {
      throw Exception('Failed to update department: $e');
    }
  }

  /// Delete department (soft delete by deactivating)
  Future<void> deleteDepartment(String id) async {
    try {
      await _supabase.from('departments').update({
        'is_active': false,
      }).eq('id', id);
    } catch (e) {
      throw Exception('Failed to delete department: $e');
    }
  }

  /// Toggle department active status
  Future<void> toggleDepartmentStatus(String id, bool isActive) async {
    try {
      await _supabase.from('departments').update({
        'is_active': isActive,
      }).eq('id', id);
    } catch (e) {
      throw Exception('Failed to toggle department status: $e');
    }
  }
}
