import '../../core/enums/transaction_status.dart';
import '../../core/enums/transaction_type.dart';
import '../../domain/entities/transaction.dart';

/// Transaction data model with JSON serialization
class TransactionModel extends Transaction {
  const TransactionModel({
    required super.id,
    required super.transactionNumber,
    required super.transactionType,
    required super.deviceId,
    super.fromUserId,
    required super.toUserId,
    required super.quantity,
    super.departmentId,
    required super.status,
    super.formData,
    super.rejectionReason,
    super.initiatedBy,
    required super.createdAt,
    super.userSignedAt,
    super.photoAttachedAt,
    super.completedAt,
    required super.updatedAt,
    super.issuerSignatureId,
    super.receiverSignatureId,
    super.pdfUrl,
  });

  /// Create model from JSON
  factory TransactionModel.fromJson(Map<String, dynamic> json) {
    return TransactionModel(
      id: json['id'] as String,
      transactionNumber: json['transaction_number'] as String,
      transactionType:
          TransactionType.fromString(json['transaction_type'] as String),
      deviceId: json['device_id'] as String,
      fromUserId: json['from_user_id'] as String?,
      toUserId: json['to_user_id'] as String,
      quantity: json['quantity'] as int,
      departmentId: json['department_id'] as String?,
      status: TransactionStatus.fromString(json['status'] as String),
      formData: json['form_data'] as Map<String, dynamic>?,
      rejectionReason: json['rejection_reason'] as String?,
      initiatedBy: json['initiated_by'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
      userSignedAt: json['user_signed_at'] != null
          ? DateTime.parse(json['user_signed_at'] as String)
          : null,
      photoAttachedAt: json['photo_attached_at'] != null
          ? DateTime.parse(json['photo_attached_at'] as String)
          : null,
      completedAt: json['completed_at'] != null
          ? DateTime.parse(json['completed_at'] as String)
          : null,
      updatedAt: DateTime.parse(json['updated_at'] as String),
      issuerSignatureId: json['issuer_signature_id'] as String?,
      receiverSignatureId: json['receiver_signature_id'] as String?,
      pdfUrl: json['pdf_url'] as String?,
    );
  }

  /// Convert model to JSON
  Map<String, dynamic> toJson({bool forCreate = false}) {
    final json = <String, dynamic>{
      'transaction_number': transactionNumber,
      'transaction_type': transactionType.toJson(),
      'device_id': deviceId,
      'from_user_id': fromUserId,
      'to_user_id': toUserId,
      'quantity': quantity,
      'department_id': departmentId,
      'status': status.toJson(),
      'form_data': formData,
      'rejection_reason': rejectionReason,
      'initiated_by': initiatedBy,
      'issuer_signature_id': issuerSignatureId,
      'receiver_signature_id': receiverSignatureId,
      'pdf_url': pdfUrl,
    };

    // Only include these fields when not creating (database generates them)
    if (!forCreate) {
      json['id'] = id;
      json['created_at'] = createdAt.toIso8601String();
      json['updated_at'] = updatedAt.toIso8601String();
      json['user_signed_at'] = userSignedAt?.toIso8601String();
      json['photo_attached_at'] = photoAttachedAt?.toIso8601String();
      json['completed_at'] = completedAt?.toIso8601String();
    }

    return json;
  }

  /// Create model from entity
  factory TransactionModel.fromEntity(Transaction transaction) {
    return TransactionModel(
      id: transaction.id,
      transactionNumber: transaction.transactionNumber,
      transactionType: transaction.transactionType,
      deviceId: transaction.deviceId,
      fromUserId: transaction.fromUserId,
      toUserId: transaction.toUserId,
      quantity: transaction.quantity,
      departmentId: transaction.departmentId,
      status: transaction.status,
      formData: transaction.formData,
      rejectionReason: transaction.rejectionReason,
      initiatedBy: transaction.initiatedBy,
      createdAt: transaction.createdAt,
      userSignedAt: transaction.userSignedAt,
      photoAttachedAt: transaction.photoAttachedAt,
      completedAt: transaction.completedAt,
      updatedAt: transaction.updatedAt,
      issuerSignatureId: transaction.issuerSignatureId,
      receiverSignatureId: transaction.receiverSignatureId,
      pdfUrl: transaction.pdfUrl,
    );
  }

  /// Convert model to entity
  Transaction toEntity() => this;
}
