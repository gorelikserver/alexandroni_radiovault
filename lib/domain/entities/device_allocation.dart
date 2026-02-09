/// Device allocation entity representing the assignment of devices to users
/// Tracks current and historical allocations with department information
class DeviceAllocation {
  final String id;
  final String deviceId;
  final String userId;
  final int quantity;
  final String departmentId; // FK to departments table
  final String status; // 'active', 'returned', 'cancelled'
  final String? allocatedBy; // User ID who created the allocation
  final DateTime allocatedAt;
  final DateTime? returnedAt; // Null if still active
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;

  const DeviceAllocation({
    required this.id,
    required this.deviceId,
    required this.userId,
    required this.quantity,
    required this.departmentId,
    required this.status,
    this.allocatedBy,
    required this.allocatedAt,
    this.returnedAt,
    this.notes,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Check if allocation is currently active
  bool get isActive => status == 'active' && returnedAt == null;

  /// Check if allocation has been returned
  bool get isReturned => returnedAt != null || status == 'returned';

  /// Get allocation duration (for active allocations, duration until now)
  Duration get allocationDuration {
    final endTime = returnedAt ?? DateTime.now();
    return endTime.difference(allocatedAt);
  }

  /// Copy with method for updates
  DeviceAllocation copyWith({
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
    return DeviceAllocation(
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

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is DeviceAllocation &&
        other.id == id &&
        other.deviceId == deviceId &&
        other.userId == userId &&
        other.quantity == quantity &&
        other.departmentId == departmentId &&
        other.status == status;
  }

  @override
  int get hashCode {
    return Object.hash(
      id,
      deviceId,
      userId,
      quantity,
      departmentId,
      status,
    );
  }

  @override
  String toString() {
    return 'DeviceAllocation(id: $id, deviceId: $deviceId, userId: $userId, '
        'quantity: $quantity, departmentId: $departmentId, status: $status, '
        'isActive: $isActive)';
  }
}
