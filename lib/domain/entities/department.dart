import 'package:equatable/equatable.dart';

/// Department entity - represents a department in the organization
class Department extends Equatable {
  final String id;
  final String name;
  final String? description;
  final String? managerId;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Department({
    required this.id,
    required this.name,
    this.description,
    this.managerId,
    this.isActive = true,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Create a copy with updated fields
  Department copyWith({
    String? id,
    String? name,
    String? description,
    String? managerId,
    bool? isActive,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Department(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      managerId: managerId ?? this.managerId,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        name,
        description,
        managerId,
        isActive,
        createdAt,
        updatedAt,
      ];
}
