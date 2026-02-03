import '../../domain/entities/department.dart';

/// Department data model with JSON serialization
class DepartmentModel extends Department {
  const DepartmentModel({
    required super.id,
    required super.name,
    super.description,
    super.managerId,
    super.isActive,
    required super.createdAt,
    required super.updatedAt,
  });

  /// Create model from JSON
  factory DepartmentModel.fromJson(Map<String, dynamic> json) {
    return DepartmentModel(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String?,
      managerId: json['manager_id'] as String?,
      isActive: json['is_active'] as bool? ?? true,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }

  /// Convert model to JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'manager_id': managerId,
      'is_active': isActive,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  /// Create model from entity
  factory DepartmentModel.fromEntity(Department department) {
    return DepartmentModel(
      id: department.id,
      name: department.name,
      description: department.description,
      managerId: department.managerId,
      isActive: department.isActive,
      createdAt: department.createdAt,
      updatedAt: department.updatedAt,
    );
  }

  /// Convert model to entity
  Department toEntity() => this;
}
