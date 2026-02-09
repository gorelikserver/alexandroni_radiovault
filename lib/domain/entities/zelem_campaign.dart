import 'package:equatable/equatable.dart';

/// ZELEM Campaign entity - Inventory verification campaign
class ZelemCampaign extends Equatable {
  final String id;
  final String name;
  final String? description;
  final String createdBy;
  final DateTime startDate;
  final DateTime? endDate;
  final String status; // 'active', 'completed', 'cancelled'
  final List<String> targetDepartmentIds; // FK array to departments table
  final bool canCloseIncomplete;
  final DateTime createdAt;
  final DateTime updatedAt;

  const ZelemCampaign({
    required this.id,
    required this.name,
    this.description,
    required this.createdBy,
    required this.startDate,
    this.endDate,
    required this.status,
    required this.targetDepartmentIds,
    required this.canCloseIncomplete,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Check if campaign is active
  bool get isActive => status == 'active';

  /// Check if campaign is completed
  bool get isCompleted => status == 'completed';

  /// Check if campaign is cancelled
  bool get isCancelled => status == 'cancelled';

  /// Get campaign duration
  Duration? get duration {
    if (endDate == null) return null;
    return endDate!.difference(startDate);
  }

  @override
  List<Object?> get props => [
        id,
        name,
        description,
        createdBy,
        startDate,
        endDate,
        status,
        targetDepartmentIds,
        canCloseIncomplete,
        createdAt,
        updatedAt,
      ];

  ZelemCampaign copyWith({
    String? id,
    String? name,
    String? description,
    String? createdBy,
    DateTime? startDate,
    DateTime? endDate,
    String? status,
    List<String>? targetDepartmentIds,
    bool? canCloseIncomplete,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ZelemCampaign(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      createdBy: createdBy ?? this.createdBy,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      status: status ?? this.status,
      targetDepartmentIds: targetDepartmentIds ?? this.targetDepartmentIds,
      canCloseIncomplete: canCloseIncomplete ?? this.canCloseIncomplete,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
