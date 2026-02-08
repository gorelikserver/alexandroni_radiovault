import 'package:flutter/material.dart';

/// Type of transaction
enum TransactionType {
  transfer,
  allocation,
  return_,
  adjustment;

  /// Convert type to Hebrew string
  String get hebrewName {
    switch (this) {
      case TransactionType.transfer:
        return 'העברה';
      case TransactionType.allocation:
        return 'הקצאה';
      case TransactionType.return_:
        return 'החזרה';
      case TransactionType.adjustment:
        return 'התאמה';
    }
  }

  /// Type color for UI display
  Color get color {
    switch (this) {
      case TransactionType.transfer:
        return Colors.blue;
      case TransactionType.allocation:
        return Colors.green;
      case TransactionType.return_:
        return Colors.orange;
      case TransactionType.adjustment:
        return Colors.purple;
    }
  }

  /// Type icon for UI display
  IconData get icon {
    switch (this) {
      case TransactionType.transfer:
        return Icons.swap_horiz;
      case TransactionType.allocation:
        return Icons.assignment;
      case TransactionType.return_:
        return Icons.keyboard_return;
      case TransactionType.adjustment:
        return Icons.tune;
    }
  }

  /// Convert from string
  static TransactionType fromString(String type) {
    switch (type.toLowerCase()) {
      case 'transfer':
        return TransactionType.transfer;
      case 'allocation':
        return TransactionType.allocation;
      case 'return':
        return TransactionType.return_;
      case 'adjustment':
        return TransactionType.adjustment;
      default:
        throw ArgumentError('Invalid type: $type');
    }
  }

  /// Convert to string for database
  String toJson() {
    switch (this) {
      case TransactionType.transfer:
        return 'transfer';
      case TransactionType.allocation:
        return 'allocation';
      case TransactionType.return_:
        return 'return';
      case TransactionType.adjustment:
        return 'adjustment';
    }
  }
}
