import 'package:equatable/equatable.dart';
import '../../core/enums/transaction_status.dart';
import '../../core/enums/transaction_type.dart';

/// Transaction entity - represents a device transaction
class Transaction extends Equatable {
  final String id;
  final String transactionNumber;
  final TransactionType transactionType;
  final String deviceId;
  final String? fromUserId;
  final String toUserId;
  final int quantity;
  final String? department;
  final TransactionStatus status;
  final Map<String, dynamic>? formData;
  final String? rejectionReason;
  final String? initiatedBy;
  final DateTime createdAt;
  final DateTime? userSignedAt;
  final DateTime? photoAttachedAt;
  final DateTime? completedAt;
  final DateTime updatedAt;

  const Transaction({
    required this.id,
    required this.transactionNumber,
    required this.transactionType,
    required this.deviceId,
    this.fromUserId,
    required this.toUserId,
    required this.quantity,
    this.department,
    required this.status,
    this.formData,
    this.rejectionReason,
    this.initiatedBy,
    required this.createdAt,
    this.userSignedAt,
    this.photoAttachedAt,
    this.completedAt,
    required this.updatedAt,
  });

  /// Check if transaction can be signed
  bool get canBeSigned => status.canBeSigned;

  /// Check if photo can be attached
  bool get canAttachPhoto => status.canAttachPhoto;

  /// Check if transaction can be completed
  bool get canBeCompleted => status.canBeCompleted;

  /// Check if transaction can be rejected
  bool get canBeRejected => status.canBeRejected;

  /// Check if transaction is in final state
  bool get isFinal => status.isFinal;

  /// Check if specific user is involved in transaction
  bool isUserInvolved(String userId) {
    return userId == toUserId ||
        userId == fromUserId ||
        userId == initiatedBy;
  }

  /// Get duration since creation
  Duration get duration => DateTime.now().difference(createdAt);

  /// Create a copy with updated fields
  Transaction copyWith({
    String? id,
    String? transactionNumber,
    TransactionType? transactionType,
    String? deviceId,
    String? fromUserId,
    String? toUserId,
    int? quantity,
    String? department,
    TransactionStatus? status,
    Map<String, dynamic>? formData,
    String? rejectionReason,
    String? initiatedBy,
    DateTime? createdAt,
    DateTime? userSignedAt,
    DateTime? photoAttachedAt,
    DateTime? completedAt,
    DateTime? updatedAt,
  }) {
    return Transaction(
      id: id ?? this.id,
      transactionNumber: transactionNumber ?? this.transactionNumber,
      transactionType: transactionType ?? this.transactionType,
      deviceId: deviceId ?? this.deviceId,
      fromUserId: fromUserId ?? this.fromUserId,
      toUserId: toUserId ?? this.toUserId,
      quantity: quantity ?? this.quantity,
      department: department ?? this.department,
      status: status ?? this.status,
      formData: formData ?? this.formData,
      rejectionReason: rejectionReason ?? this.rejectionReason,
      initiatedBy: initiatedBy ?? this.initiatedBy,
      createdAt: createdAt ?? this.createdAt,
      userSignedAt: userSignedAt ?? this.userSignedAt,
      photoAttachedAt: photoAttachedAt ?? this.photoAttachedAt,
      completedAt: completedAt ?? this.completedAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        transactionNumber,
        transactionType,
        deviceId,
        fromUserId,
        toUserId,
        quantity,
        department,
        status,
        formData,
        rejectionReason,
        initiatedBy,
        createdAt,
        userSignedAt,
        photoAttachedAt,
        completedAt,
        updatedAt,
      ];
}
