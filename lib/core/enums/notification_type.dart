import 'package:flutter/material.dart';

/// Notification types with display properties
enum NotificationType {
  deviceAdded,
  deviceUpdated,
  deviceDeleted,
  transactionPending,
  transactionSigned,
  transactionCompleted,
  lowStock,
  userAdded,
  userUpdated,
  systemAlert;

  String get displayName {
    switch (this) {
      case NotificationType.deviceAdded:
        return 'מכשיר נוסף';
      case NotificationType.deviceUpdated:
        return 'מכשיר עודכן';
      case NotificationType.deviceDeleted:
        return 'מכשיר נמחק';
      case NotificationType.transactionPending:
        return 'העברה ממתינה';
      case NotificationType.transactionSigned:
        return 'העברה נחתמה';
      case NotificationType.transactionCompleted:
        return 'העברה הושלמה';
      case NotificationType.lowStock:
        return 'מלאי נמוך';
      case NotificationType.userAdded:
        return 'משתמש נוסף';
      case NotificationType.userUpdated:
        return 'משתמש עודכן';
      case NotificationType.systemAlert:
        return 'התראת מערכת';
    }
  }

  Color get color {
    switch (this) {
      case NotificationType.deviceAdded:
      case NotificationType.userAdded:
        return Colors.green;
      case NotificationType.deviceUpdated:
      case NotificationType.userUpdated:
        return Colors.blue;
      case NotificationType.deviceDeleted:
        return Colors.red;
      case NotificationType.transactionPending:
        return Colors.orange;
      case NotificationType.transactionSigned:
        return Colors.amber;
      case NotificationType.transactionCompleted:
        return Colors.green;
      case NotificationType.lowStock:
      case NotificationType.systemAlert:
        return Colors.red;
    }
  }

  IconData get icon {
    switch (this) {
      case NotificationType.deviceAdded:
        return Icons.add_circle;
      case NotificationType.deviceUpdated:
        return Icons.update;
      case NotificationType.deviceDeleted:
        return Icons.delete;
      case NotificationType.transactionPending:
        return Icons.pending;
      case NotificationType.transactionSigned:
        return Icons.edit;
      case NotificationType.transactionCompleted:
        return Icons.check_circle;
      case NotificationType.lowStock:
        return Icons.warning;
      case NotificationType.userAdded:
        return Icons.person_add;
      case NotificationType.userUpdated:
        return Icons.person;
      case NotificationType.systemAlert:
        return Icons.notifications_active;
    }
  }

  /// Convert from string (snake_case from database)
  static NotificationType fromString(String type) {
    switch (type.toLowerCase()) {
      case 'device_added':
        return NotificationType.deviceAdded;
      case 'device_updated':
        return NotificationType.deviceUpdated;
      case 'device_deleted':
        return NotificationType.deviceDeleted;
      case 'transaction_pending':
        return NotificationType.transactionPending;
      case 'transaction_signed':
        return NotificationType.transactionSigned;
      case 'transaction_completed':
        return NotificationType.transactionCompleted;
      case 'low_stock':
        return NotificationType.lowStock;
      case 'user_added':
        return NotificationType.userAdded;
      case 'user_updated':
        return NotificationType.userUpdated;
      case 'system_alert':
      case 'system':
        return NotificationType.systemAlert;
      default:
        return NotificationType.systemAlert;
    }
  }

  /// Convert to JSON (snake_case for database)
  String toJson() {
    switch (this) {
      case NotificationType.deviceAdded:
        return 'device_added';
      case NotificationType.deviceUpdated:
        return 'device_updated';
      case NotificationType.deviceDeleted:
        return 'device_deleted';
      case NotificationType.transactionPending:
        return 'transaction_pending';
      case NotificationType.transactionSigned:
        return 'transaction_signed';
      case NotificationType.transactionCompleted:
        return 'transaction_completed';
      case NotificationType.lowStock:
        return 'low_stock';
      case NotificationType.userAdded:
        return 'user_added';
      case NotificationType.userUpdated:
        return 'user_updated';
      case NotificationType.systemAlert:
        return 'system_alert';
    }
  }
}
