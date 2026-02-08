import 'package:flutter/material.dart';

/// User roles in the system
enum UserRole {
  admin,
  storekeeper,
  user;

  /// Convert role to Hebrew string
  String get hebrewName {
    switch (this) {
      case UserRole.admin:
        return 'מנהל';
      case UserRole.storekeeper:
        return 'מחסנאי';
      case UserRole.user:
        return 'משתמש';
    }
  }

  /// Convert role to English string for PDFs
  String get englishName {
    switch (this) {
      case UserRole.admin:
        return 'Admin';
      case UserRole.storekeeper:
        return 'Storekeeper';
      case UserRole.user:
        return 'User';
    }
  }

  /// Role color for UI display
  Color get color {
    switch (this) {
      case UserRole.admin:
        return Colors.purple;
      case UserRole.storekeeper:
        return Colors.blue;
      case UserRole.user:
        return Colors.green;
    }
  }

  /// Role icon for UI display
  IconData get icon {
    switch (this) {
      case UserRole.admin:
        return Icons.admin_panel_settings;
      case UserRole.storekeeper:
        return Icons.inventory;
      case UserRole.user:
        return Icons.person;
    }
  }

  /// Convert from string
  static UserRole fromString(String role) {
    switch (role.toLowerCase()) {
      case 'admin':
        return UserRole.admin;
      case 'storekeeper':
        return UserRole.storekeeper;
      case 'user':
        return UserRole.user;
      default:
        throw ArgumentError('Invalid role: $role');
    }
  }

  /// Convert to string for database
  String toJson() => name;

  /// Check if user can manage inventory (devices, allocations, transactions)
  /// Admin is super-storekeeper with full inventory access
  /// Storekeeper can manage all inventory
  /// Regular users cannot manage inventory
  bool get canManageInventory =>
      this == UserRole.admin || this == UserRole.storekeeper;

  /// Check if user can manage users and departments
  /// Only admins can manage users
  bool get canManageUsers => this == UserRole.admin;

  /// Check if user can create transactions
  /// Admin and storekeeper can initiate any transaction
  /// Regular users can only create transactions to admin/storekeeper
  bool get canCreateTransactions =>
      this == UserRole.admin || this == UserRole.storekeeper;

  /// Check if this role can be a transaction recipient from regular users
  /// Regular users can only send transactions to admin/storekeeper
  bool get canReceiveFromUsers =>
      this == UserRole.admin || this == UserRole.storekeeper;

  /// Check if user can view all departments' inventory
  /// Admin and storekeeper see all departments
  /// Regular users see only their department
  bool get canViewAllDepartments =>
      this == UserRole.admin || this == UserRole.storekeeper;
}
