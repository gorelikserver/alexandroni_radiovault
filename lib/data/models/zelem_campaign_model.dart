import '../../domain/entities/zelem_campaign.dart';

class ZelemCampaignModel extends ZelemCampaign {
  const ZelemCampaignModel({
    required super.id,
    required super.name,
    super.description,
    required super.createdBy,
    required super.startDate,
    super.endDate,
    required super.status,
    required super.targetDepartmentIds,
    required super.canCloseIncomplete,
    required super.createdAt,
    required super.updatedAt,
  });

  factory ZelemCampaignModel.fromJson(Map<String, dynamic> json) {
    return ZelemCampaignModel(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String?,
      createdBy: json['created_by'] as String,
      startDate: DateTime.parse(json['start_date'] as String),
      endDate:
          json['end_date'] != null ? DateTime.parse(json['end_date'] as String) : null,
      status: json['status'] as String,
      targetDepartmentIds: (json['target_department_ids'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          [],
      canCloseIncomplete: json['can_close_incomplete'] as bool? ?? false,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'created_by': createdBy,
      'start_date': startDate.toIso8601String(),
      'end_date': endDate?.toIso8601String(),
      'status': status,
      'target_department_ids': targetDepartmentIds,
      'can_close_incomplete': canCloseIncomplete,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory ZelemCampaignModel.fromEntity(ZelemCampaign entity) {
    return ZelemCampaignModel(
      id: entity.id,
      name: entity.name,
      description: entity.description,
      createdBy: entity.createdBy,
      startDate: entity.startDate,
      endDate: entity.endDate,
      status: entity.status,
      targetDepartmentIds: entity.targetDepartmentIds,
      canCloseIncomplete: entity.canCloseIncomplete,
      createdAt: entity.createdAt,
      updatedAt: entity.updatedAt,
    );
  }
}
