import 'package:flutter/material.dart';

/// Device status in the system
enum DeviceStatus {
  available,        // In inventory, ready to check out
  checkedOut,       // Currently with a department
  inTransit,        // Being transferred
  maintenance,      // Under repair/maintenance
  broken,           // Faulty, needs replacement
  returnedToWarehouse, // Sent back to main storage
  retired;          // Permanently decommissioned

  /// Convert status to Hebrew string
  String get hebrewName {
    switch (this) {
      case DeviceStatus.available:
        return 'זמין במלאי';
      case DeviceStatus.checkedOut:
        return 'במחלקה';
      case DeviceStatus.inTransit:
        return 'בהעברה';
      case DeviceStatus.maintenance:
        return 'בתחזוקה';
      case DeviceStatus.broken:
        return 'תקול - דורש החלפה';
      case DeviceStatus.returnedToWarehouse:
        return 'הוחזר למחסן ראשי';
      case DeviceStatus.retired:
        return 'הוצא משימוש לצמיתות';
    }
  }

  /// Status color for UI display
  Color get color {
    switch (this) {
      case DeviceStatus.available:
        return Colors.green;
      case DeviceStatus.checkedOut:
        return Colors.blue;
      case DeviceStatus.inTransit:
        return Colors.purple;
      case DeviceStatus.maintenance:
        return Colors.orange;
      case DeviceStatus.broken:
        return Colors.red.shade700;
      case DeviceStatus.returnedToWarehouse:
        return Colors.grey;
      case DeviceStatus.retired:
        return Colors.black54;
    }
  }

  /// Convert from string
  static DeviceStatus fromString(String status) {
    switch (status.toLowerCase()) {
      case 'available':
        return DeviceStatus.available;
      case 'checkedout':
      case 'checked_out':
        return DeviceStatus.checkedOut;
      case 'intransit':
      case 'in_transit':
        return DeviceStatus.inTransit;
      case 'maintenance':
        return DeviceStatus.maintenance;
      case 'broken':
        return DeviceStatus.broken;
      case 'returnedtowarehouse':
      case 'returned_to_warehouse':
        return DeviceStatus.returnedToWarehouse;
      case 'retired':
        return DeviceStatus.retired;
      default:
        throw ArgumentError('Invalid status: $status');
    }
  }

  /// Convert to string for database
  String toJson() => name;

  /// Check if device is available for allocation
  bool get isAvailable => this == DeviceStatus.available;

  /// Check if device is in active circulation (not broken/retired/warehouse)
  bool get isInCirculation =>
      this == DeviceStatus.available ||
      this == DeviceStatus.checkedOut ||
      this == DeviceStatus.inTransit;

  /// Check if device needs attention (broken/maintenance)
  bool get needsAttention =>
      this == DeviceStatus.broken ||
      this == DeviceStatus.maintenance;

  /// Check if device is out of active inventory
  bool get isInactive =>
      this == DeviceStatus.returnedToWarehouse ||
      this == DeviceStatus.retired;
}
