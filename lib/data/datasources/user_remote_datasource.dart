import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/entities/app_user.dart';
import '../models/user_model.dart';
import '../services/supabase_service.dart';

/// Remote data source for users using Supabase
class UserRemoteDataSource {
  final SupabaseClient _supabase;

  UserRemoteDataSource([SupabaseClient? supabase])
      : _supabase = supabase ?? SupabaseService.client;

  /// Get all users
  Future<List<AppUser>> getUsers() async {
    try {
      final response = await _supabase
          .from('users')
          .select()
          .eq('is_active', true)
          .order('created_at', ascending: false);

      return (response as List)
          .map((json) => UserModel.fromJson(json))
          .toList();
    } catch (e) {
      throw Exception('Failed to fetch users: $e');
    }
  }

  /// Get user by ID
  Future<AppUser> getUserById(String id) async {
    try {
      final response =
          await _supabase.from('users').select().eq('id', id).single();

      return UserModel.fromJson(response);
    } catch (e) {
      throw Exception('Failed to fetch user: $e');
    }
  }

  /// Create new user (auth + profile)
  Future<AppUser> createUser(AppUser user, String password) async {
    try {
      // Create auth user with metadata for auto-trigger
      final authResponse = await _supabase.auth.signUp(
        email: user.email,
        password: password,
        data: {
          'full_name': user.fullName,
          'role': user.role.name,
          'department_id': user.departmentId,
          'phone': user.phone,
        },
      );

      if (authResponse.user == null) {
        throw Exception('Failed to create auth user');
      }

      final userId = authResponse.user!.id;

      // Wait a moment for trigger to complete
      await Future.delayed(const Duration(milliseconds: 500));

      // Update the auto-created profile with full details
      final model = UserModel.fromEntity(user);
      final updateData = model.toJson();
      updateData.remove('id'); // Don't update ID
      updateData.remove('created_at'); // Don't update created_at

      final response = await _supabase
          .from('users')
          .update(updateData)
          .eq('id', userId)
          .select()
          .single();

      return UserModel.fromJson(response);
    } catch (e) {
      throw Exception('Failed to create user: $e');
    }
  }

  /// Update user
  Future<AppUser> updateUser(AppUser user) async {
    try {
      final model = UserModel.fromEntity(user);
      final response = await _supabase
          .from('users')
          .update(model.toJson())
          .eq('id', user.id)
          .select()
          .single();

      return UserModel.fromJson(response);
    } catch (e) {
      throw Exception('Failed to update user: $e');
    }
  }

  /// Delete user (soft delete by deactivating)
  Future<void> deleteUser(String id) async {
    try {
      await _supabase.from('users').update({
        'is_active': false,
      }).eq('id', id);
    } catch (e) {
      throw Exception('Failed to delete user: $e');
    }
  }

  /// Toggle user active status
  Future<void> toggleUserStatus(String id, bool isActive) async {
    try {
      await _supabase.from('users').update({
        'is_active': isActive,
      }).eq('id', id);
    } catch (e) {
      throw Exception('Failed to toggle user status: $e');
    }
  }

  /// Get users by role(s)
  /// Used to filter recipient dropdown to show only admin/storekeeper
  Future<List<AppUser>> getUsersByRole(List<String> roles) async {
    try {
      final response = await _supabase
          .from('users')
          .select()
          .inFilter('role', roles)
          .eq('is_active', true)
          .order('full_name', ascending: true);

      return (response as List)
          .map((json) => UserModel.fromJson(json))
          .toList();
    } catch (e) {
      throw Exception('Failed to fetch users by role: $e');
    }
  }

  /// Get users by department ID
  /// Used to show department members
  Future<List<AppUser>> getUsersByDepartment(String departmentId) async {
    try {
      final response = await _supabase
          .from('users')
          .select()
          .eq('department_id', departmentId)
          .eq('is_active', true)
          .order('full_name', ascending: true);

      return (response as List)
          .map((json) => UserModel.fromJson(json))
          .toList();
    } catch (e) {
      throw Exception('Failed to fetch users by department: $e');
    }
  }
}
