import 'package:flutter/material.dart';

/// Device status in the system
enum DeviceStatus {
  active,
  inactive,
  maintenance,
  retired;

  /// Convert status to Hebrew string
  String get hebrewName {
    switch (this) {
      case DeviceStatus.active:
        return 'פעיל';
      case DeviceStatus.inactive:
        return 'לא פעיל';
      case DeviceStatus.maintenance:
        return 'בתחזוקה';
      case DeviceStatus.retired:
        return 'הוצא משימוש';
    }
  }

  /// Status color for UI display
  Color get color {
    switch (this) {
      case DeviceStatus.active:
        return Colors.green;
      case DeviceStatus.inactive:
        return Colors.grey;
      case DeviceStatus.maintenance:
        return Colors.orange;
      case DeviceStatus.retired:
        return Colors.red;
    }
  }

  /// Convert from string
  static DeviceStatus fromString(String status) {
    switch (status.toLowerCase()) {
      case 'active':
        return DeviceStatus.active;
      case 'inactive':
        return DeviceStatus.inactive;
      case 'maintenance':
        return DeviceStatus.maintenance;
      case 'retired':
        return DeviceStatus.retired;
      default:
        throw ArgumentError('Invalid status: $status');
    }
  }

  /// Convert to string for database
  String toJson() => name;

  /// Check if device is available for allocation
  bool get isAvailable => this == DeviceStatus.active;
}
