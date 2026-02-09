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
  final String? departmentId; // FK to departments table
  final TransactionStatus status;
  final Map<String, dynamic>? formData;
  final String? rejectionReason;
  final String? initiatedBy;
  final DateTime createdAt;
  final DateTime? userSignedAt;
  final DateTime? photoAttachedAt;
  final DateTime? completedAt;
  final DateTime updatedAt;
  final String? issuerSignatureId;
  final String? receiverSignatureId;
  final String? pdfUrl;

  const Transaction({
    required this.id,
    required this.transactionNumber,
    required this.transactionType,
    required this.deviceId,
    this.fromUserId,
    required this.toUserId,
    required this.quantity,
    this.departmentId,
    required this.status,
    this.formData,
    this.rejectionReason,
    this.initiatedBy,
    required this.createdAt,
    this.userSignedAt,
    this.photoAttachedAt,
    this.completedAt,
    required this.updatedAt,
    this.issuerSignatureId,
    this.receiverSignatureId,
    this.pdfUrl,
  });

  /// Check if transaction can be signed
  bool get canBeSigned => status.canBeSigned;

  /// Check if receiver signature is needed
  bool get needsReceiverSignature => status.needsReceiverSignature;

  /// Check if transaction can be completed
  bool get canBeCompleted => status.canBeCompleted;

  /// Check if issuer has signed
  bool get hasIssuerSignature => issuerSignatureId != null;

  /// Check if receiver has signed
  bool get hasReceiverSignature => receiverSignatureId != null;

  /// Check if both parties have signed
  bool get hasBothSignatures => hasIssuerSignature && hasReceiverSignature;

  /// Check if PDF has been generated
  bool get hasPDF => pdfUrl != null;

  /// Check if transaction can be rejected
  bool get canBeRejected => status.canBeRejected;

  /// Check if transaction is in final state
  bool get isFinal => status.isFinal;

  /// Check if specific user is involved in transaction
  bool isUserInvolved(String userId) {
    return userId == toUserId || userId == fromUserId || userId == initiatedBy;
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
    String? departmentId,
    TransactionStatus? status,
    Map<String, dynamic>? formData,
    String? rejectionReason,
    String? initiatedBy,
    DateTime? createdAt,
    DateTime? userSignedAt,
    DateTime? photoAttachedAt,
    DateTime? completedAt,
    DateTime? updatedAt,
    String? issuerSignatureId,
    String? receiverSignatureId,
    String? pdfUrl,
  }) {
    return Transaction(
      id: id ?? this.id,
      transactionNumber: transactionNumber ?? this.transactionNumber,
      transactionType: transactionType ?? this.transactionType,
      deviceId: deviceId ?? this.deviceId,
      fromUserId: fromUserId ?? this.fromUserId,
      toUserId: toUserId ?? this.toUserId,
      quantity: quantity ?? this.quantity,
      departmentId: departmentId ?? this.departmentId,
      status: status ?? this.status,
      formData: formData ?? this.formData,
      rejectionReason: rejectionReason ?? this.rejectionReason,
      initiatedBy: initiatedBy ?? this.initiatedBy,
      createdAt: createdAt ?? this.createdAt,
      userSignedAt: userSignedAt ?? this.userSignedAt,
      photoAttachedAt: photoAttachedAt ?? this.photoAttachedAt,
      completedAt: completedAt ?? this.completedAt,
      updatedAt: updatedAt ?? this.updatedAt,
      issuerSignatureId: issuerSignatureId ?? this.issuerSignatureId,
      receiverSignatureId: receiverSignatureId ?? this.receiverSignatureId,
      pdfUrl: pdfUrl ?? this.pdfUrl,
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
        departmentId,
        status,
        formData,
        rejectionReason,
        initiatedBy,
        createdAt,
        userSignedAt,
        photoAttachedAt,
        completedAt,
        updatedAt,
        issuerSignatureId,
        receiverSignatureId,
        pdfUrl,
      ];
}
