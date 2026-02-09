import '../../domain/entities/zelem_response.dart';

class ZelemResponseModel extends ZelemResponse {
  const ZelemResponseModel({
    required super.id,
    required super.campaignId,
    required super.userId,
    super.signatureId,
    super.completedAt,
    required super.departmentId,
    required super.totalDiscrepancies,
    required super.hasMajorDiscrepancies,
    super.notes,
    required super.createdAt,
    required super.updatedAt,
  });

  factory ZelemResponseModel.fromJson(Map<String, dynamic> json) {
    return ZelemResponseModel(
      id: json['id'] as String,
      campaignId: json['campaign_id'] as String,
      userId: json['user_id'] as String,
      signatureId: json['signature_id'] as String?,
      completedAt: json['completed_at'] != null
          ? DateTime.parse(json['completed_at'] as String)
          : null,
      departmentId: json['department_id'] as String,
      totalDiscrepancies: json['total_discrepancies'] as int? ?? 0,
      hasMajorDiscrepancies: json['has_major_discrepancies'] as bool? ?? false,
      notes: json['notes'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'campaign_id': campaignId,
      'user_id': userId,
      'signature_id': signatureId,
      'completed_at': completedAt?.toIso8601String(),
      'department_id': departmentId,
      'total_discrepancies': totalDiscrepancies,
      'has_major_discrepancies': hasMajorDiscrepancies,
      'notes': notes,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory ZelemResponseModel.fromEntity(ZelemResponse entity) {
    return ZelemResponseModel(
      id: entity.id,
      campaignId: entity.campaignId,
      userId: entity.userId,
      signatureId: entity.signatureId,
      completedAt: entity.completedAt,
      departmentId: entity.departmentId,
      totalDiscrepancies: entity.totalDiscrepancies,
      hasMajorDiscrepancies: entity.hasMajorDiscrepancies,
      notes: entity.notes,
      createdAt: entity.createdAt,
      updatedAt: entity.updatedAt,
    );
  }
}
