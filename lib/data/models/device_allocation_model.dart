import '../../domain/entities/device_allocation.dart';

/// Data model for device allocation with JSON serialization
class DeviceAllocationModel extends DeviceAllocation {
  const DeviceAllocationModel({
    required super.id,
    required super.deviceId,
    required super.userId,
    required super.quantity,
    super.departmentId,
    required super.status,
    super.allocatedBy,
    required super.allocatedAt,
    super.returnedAt,
    super.notes,
    required super.createdAt,
    required super.updatedAt,
  });

  /// Create model from entity
  factory DeviceAllocationModel.fromEntity(DeviceAllocation entity) {
    return DeviceAllocationModel(
      id: entity.id,
      deviceId: entity.deviceId,
      userId: entity.userId,
      quantity: entity.quantity,
      departmentId: entity.departmentId,
      status: entity.status,
      allocatedBy: entity.allocatedBy,
      allocatedAt: entity.allocatedAt,
      returnedAt: entity.returnedAt,
      notes: entity.notes,
      createdAt: entity.createdAt,
      updatedAt: entity.updatedAt,
    );
  }

  /// Create model from JSON
  factory DeviceAllocationModel.fromJson(Map<String, dynamic> json) {
    return DeviceAllocationModel(
      id: json['id'] as String,
      deviceId: json['device_id'] as String,
      userId: json['user_id'] as String,
      quantity: json['quantity'] as int,
      departmentId: json['department_id'] as String?,
      status: json['status'] as String? ?? 'active',
      allocatedBy: json['allocated_by'] as String?,
      allocatedAt: DateTime.parse(json['allocated_at'] as String),
      returnedAt: json['returned_at'] != null
          ? DateTime.parse(json['returned_at'] as String)
          : null,
      notes: json['notes'] as String?,
      createdAt: json['created_at'] != null ? DateTime.parse(json['created_at'] as String) : DateTime.now(),
      updatedAt: json['updated_at'] != null ? DateTime.parse(json['updated_at'] as String) : DateTime.now(),
    );
  }

  /// Convert model to JSON
  Map<String, dynamic> toJson({bool forCreate = false}) {
    final json = {
      'device_id': deviceId,
      'user_id': userId,
      'quantity': quantity,
      'department_id': departmentId,
      'status': status,
      'allocated_by': allocatedBy,
      'allocated_at': allocatedAt.toIso8601String(),
      'returned_at': returnedAt?.toIso8601String(),
      'notes': notes,
    };

    if (!forCreate) {
      json['id'] = id;
      json['created_at'] = createdAt.toIso8601String();
      json['updated_at'] = updatedAt.toIso8601String();
    }

    return json;
  }

  /// Convert to entity
  DeviceAllocation toEntity() {
    return DeviceAllocation(
      id: id,
      deviceId: deviceId,
      userId: userId,
      quantity: quantity,
      departmentId: departmentId,
      status: status,
      allocatedBy: allocatedBy,
      allocatedAt: allocatedAt,
      returnedAt: returnedAt,
      notes: notes,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  @override
  DeviceAllocationModel copyWith({
    String? id,
    String? deviceId,
    String? userId,
    int? quantity,
    String? departmentId,
    String? status,
    String? allocatedBy,
    DateTime? allocatedAt,
    DateTime? returnedAt,
    String? notes,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return DeviceAllocationModel(
      id: id ?? this.id,
      deviceId: deviceId ?? this.deviceId,
      userId: userId ?? this.userId,
      quantity: quantity ?? this.quantity,
      departmentId: departmentId ?? this.departmentId,
      status: status ?? this.status,
      allocatedBy: allocatedBy ?? this.allocatedBy,
      allocatedAt: allocatedAt ?? this.allocatedAt,
      returnedAt: returnedAt ?? this.returnedAt,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
