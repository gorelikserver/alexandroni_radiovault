import 'package:equatable/equatable.dart';
import '../../core/enums/user_role.dart';

/// User entity - represents a user in the system
/// Named AppUser to avoid conflict with Supabase User class
class AppUser extends Equatable {
  final String id;
  final String email;
  final String fullName;
  final UserRole role;
  final String? departmentId; // FK to departments table
  final String? phone;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  const AppUser({
    required this.id,
    required this.email,
    required this.fullName,
    required this.role,
    this.departmentId,
    this.phone,
    this.isActive = true,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Check if user can manage devices
  bool get canManageDevices => role.canManageInventory;

  /// Check if user can manage users
  bool get canManageUsers => role.canManageUsers;

  /// Check if user can create transactions
  bool get canCreateTransactions => role.canCreateTransactions;

  /// Check if user is admin
  bool get isAdmin => role == UserRole.admin;

  /// Check if user is storekeeper
  bool get isStorekeeper => role == UserRole.storekeeper;

  /// Create a copy with updated fields
  AppUser copyWith({
    String? id,
    String? email,
    String? fullName,
    UserRole? role,
    String? departmentId,
    String? phone,
    bool? isActive,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return AppUser(
      id: id ?? this.id,
      email: email ?? this.email,
      fullName: fullName ?? this.fullName,
      role: role ?? this.role,
      departmentId: departmentId ?? this.departmentId,
      phone: phone ?? this.phone,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        email,
        fullName,
        role,
        departmentId,
        phone,
        isActive,
        createdAt,
        updatedAt,
      ];
}
