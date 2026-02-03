import 'package:flutter/material.dart';

/// Transaction workflow status
enum TransactionStatus {
  pending,
  userSigned,
  photoAttached,
  completed,
  rejected,
  cancelled;

  /// Convert status to Hebrew string
  String get hebrewName {
    switch (this) {
      case TransactionStatus.pending:
        return 'ממתין לחתימה';
      case TransactionStatus.userSigned:
        return 'נחתם, ממתין לתמונה';
      case TransactionStatus.photoAttached:
        return 'תמונה צורפה';
      case TransactionStatus.completed:
        return 'הושלם';
      case TransactionStatus.rejected:
        return 'נדחה';
      case TransactionStatus.cancelled:
        return 'בוטל';
    }
  }

  /// Status color for UI display
  Color get color {
    switch (this) {
      case TransactionStatus.pending:
        return Colors.orange;
      case TransactionStatus.userSigned:
        return Colors.amber;
      case TransactionStatus.photoAttached:
        return Colors.blue;
      case TransactionStatus.completed:
        return Colors.green;
      case TransactionStatus.rejected:
        return Colors.red;
      case TransactionStatus.cancelled:
        return Colors.grey;
    }
  }

  /// Status icon for UI display
  IconData get icon {
    switch (this) {
      case TransactionStatus.pending:
        return Icons.pending;
      case TransactionStatus.userSigned:
        return Icons.edit;
      case TransactionStatus.photoAttached:
        return Icons.photo_camera;
      case TransactionStatus.completed:
        return Icons.check_circle;
      case TransactionStatus.rejected:
        return Icons.block;
      case TransactionStatus.cancelled:
        return Icons.cancel;
    }
  }

  /// Convert from string
  static TransactionStatus fromString(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return TransactionStatus.pending;
      case 'user_signed':
        return TransactionStatus.userSigned;
      case 'photo_attached':
        return TransactionStatus.photoAttached;
      case 'completed':
        return TransactionStatus.completed;
      case 'rejected':
        return TransactionStatus.rejected;
      case 'cancelled':
        return TransactionStatus.cancelled;
      default:
        throw ArgumentError('Invalid status: $status');
    }
  }

  /// Convert to string for database (snake_case)
  String toJson() {
    switch (this) {
      case TransactionStatus.pending:
        return 'pending';
      case TransactionStatus.userSigned:
        return 'user_signed';
      case TransactionStatus.photoAttached:
        return 'photo_attached';
      case TransactionStatus.completed:
        return 'completed';
      case TransactionStatus.rejected:
        return 'rejected';
      case TransactionStatus.cancelled:
        return 'cancelled';
    }
  }

  /// Check if transaction can be signed
  bool get canBeSigned => this == TransactionStatus.pending;

  /// Check if photo can be attached
  bool get canAttachPhoto => this == TransactionStatus.userSigned;

  /// Check if transaction can be completed
  bool get canBeCompleted => this == TransactionStatus.photoAttached;

  /// Check if transaction can be rejected
  bool get canBeRejected =>
      this == TransactionStatus.pending || this == TransactionStatus.userSigned;

  /// Check if transaction is in final state
  bool get isFinal =>
      this == TransactionStatus.completed ||
      this == TransactionStatus.rejected ||
      this == TransactionStatus.cancelled;
}
