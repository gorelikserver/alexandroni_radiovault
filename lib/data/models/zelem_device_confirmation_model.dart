import '../../domain/entities/zelem_device_confirmation.dart';

class ZelemDeviceConfirmationModel extends ZelemDeviceConfirmation {
  const ZelemDeviceConfirmationModel({
    required super.id,
    required super.responseId,
    required super.deviceId,
    super.departmentId,
    required super.expectedQuantity,
    required super.confirmedQuantity,
    super.discrepancyNotes,
    required super.discrepancyPercentage,
    required super.isMajorDiscrepancy,
    required super.createdAt,
    required super.updatedAt,
  });

  factory ZelemDeviceConfirmationModel.fromJson(Map<String, dynamic> json) {
    return ZelemDeviceConfirmationModel(
      id: json['id'] as String,
      responseId: json['response_id'] as String,
      deviceId: json['device_id'] as String,
      departmentId: json['department_id'] as String?,
      expectedQuantity: json['expected_quantity'] as int,
      confirmedQuantity: json['confirmed_quantity'] as int,
      discrepancyNotes: json['discrepancy_notes'] as String?,
      discrepancyPercentage:
          (json['discrepancy_percentage'] as num?)?.toDouble() ?? 0.0,
      isMajorDiscrepancy: json['is_major_discrepancy'] as bool? ?? false,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'response_id': responseId,
      'device_id': deviceId,
      'department_id': departmentId,
      'expected_quantity': expectedQuantity,
      'confirmed_quantity': confirmedQuantity,
      'discrepancy_notes': discrepancyNotes,
      'discrepancy_percentage': discrepancyPercentage,
      'is_major_discrepancy': isMajorDiscrepancy,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory ZelemDeviceConfirmationModel.fromEntity(
      ZelemDeviceConfirmation entity) {
    return ZelemDeviceConfirmationModel(
      id: entity.id,
      responseId: entity.responseId,
      deviceId: entity.deviceId,
      departmentId: entity.departmentId,
      expectedQuantity: entity.expectedQuantity,
      confirmedQuantity: entity.confirmedQuantity,
      discrepancyNotes: entity.discrepancyNotes,
      discrepancyPercentage: entity.discrepancyPercentage,
      isMajorDiscrepancy: entity.isMajorDiscrepancy,
      createdAt: entity.createdAt,
      updatedAt: entity.updatedAt,
    );
  }
}
