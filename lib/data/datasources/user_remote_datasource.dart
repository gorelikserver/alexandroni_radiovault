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
      final response = await _supabase
          .from('users')
          .select()
          .eq('id', id)
          .single();

      return UserModel.fromJson(response);
    } catch (e) {
      throw Exception('Failed to fetch user: $e');
    }
  }

  /// Create new user (auth + profile)
  Future<AppUser> createUser(AppUser user, String password) async {
    try {
      // Create auth user
      final authResponse = await _supabase.auth.signUp(
        email: user.email,
        password: password,
      );

      if (authResponse.user == null) {
        throw Exception('Failed to create auth user');
      }

      final userId = authResponse.user!.id;

      // Create user profile
      final profileData = UserModel.fromEntity(user).toJson();
      profileData['id'] = userId; // Use auth user ID

      final response = await _supabase
          .from('users')
          .insert(profileData)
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

  /// Get users by department
  /// Used to show department members
  Future<List<AppUser>> getUsersByDepartment(String department) async {
    try {
      final response = await _supabase
          .from('users')
          .select()
          .eq('department', department)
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
