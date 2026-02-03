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

  /// Check if user can manage devices
  bool get canManageDevices => this == UserRole.admin || this == UserRole.storekeeper;

  /// Check if user can manage users
  bool get canManageUsers => this == UserRole.admin;

  /// Check if user can create transactions
  bool get canCreateTransactions => this == UserRole.admin || this == UserRole.storekeeper;
}
