import 'package:flutter/material.dart';

/// Transaction workflow status
enum TransactionStatus {
  draft,
  pendingSignatures,
  pendingReceiver,
  signaturesComplete,
  completed,
  rejected,
  cancelled;

  /// Convert status to Hebrew string
  String get hebrewName {
    switch (this) {
      case TransactionStatus.draft:
        return 'טיוטה';
      case TransactionStatus.pendingSignatures:
        return 'ממתין לחתימות';
      case TransactionStatus.pendingReceiver:
        return 'ממתין לחתימת מקבל';
      case TransactionStatus.signaturesComplete:
        return 'חתימות הושלמו';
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
      case TransactionStatus.draft:
        return Colors.grey;
      case TransactionStatus.pendingSignatures:
        return Colors.orange;
      case TransactionStatus.pendingReceiver:
        return Colors.amber;
      case TransactionStatus.signaturesComplete:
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
      case TransactionStatus.draft:
        return Icons.edit_note;
      case TransactionStatus.pendingSignatures:
        return Icons.pending;
      case TransactionStatus.pendingReceiver:
        return Icons.edit;
      case TransactionStatus.signaturesComplete:
        return Icons.done_all;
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
      case 'draft':
        return TransactionStatus.draft;
      case 'pending_signatures':
        return TransactionStatus.pendingSignatures;
      case 'pending_receiver':
        return TransactionStatus.pendingReceiver;
      case 'signatures_complete':
        return TransactionStatus.signaturesComplete;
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
      case TransactionStatus.draft:
        return 'draft';
      case TransactionStatus.pendingSignatures:
        return 'pending_signatures';
      case TransactionStatus.pendingReceiver:
        return 'pending_receiver';
      case TransactionStatus.signaturesComplete:
        return 'signatures_complete';
      case TransactionStatus.completed:
        return 'completed';
      case TransactionStatus.rejected:
        return 'rejected';
      case TransactionStatus.cancelled:
        return 'cancelled';
    }
  }

  /// Check if transaction can be signed
  bool get canBeSigned => this == TransactionStatus.pendingSignatures;

  /// Check if transaction needs receiver signature
  bool get needsReceiverSignature => this == TransactionStatus.pendingReceiver;

  /// Check if transaction can be completed
  bool get canBeCompleted => this == TransactionStatus.signaturesComplete;

  /// Check if transaction can be rejected
  bool get canBeRejected =>
      this == TransactionStatus.draft || 
      this == TransactionStatus.pendingSignatures || 
      this == TransactionStatus.pendingReceiver;

  /// Check if transaction is in final state
  bool get isFinal =>
      this == TransactionStatus.completed ||
      this == TransactionStatus.rejected ||
      this == TransactionStatus.cancelled;
}
