import 'package:equatable/equatable.dart';
import '../../core/enums/device_status.dart';

/// Device entity - represents a radio device in the inventory
class Device extends Equatable {
  final String id;
  final String deviceId; // Unique identifier for the device
  final String modelType;
  final String? description;
  final String? manufacturer;
  final String? serialNumber;
  final int totalQuantity;
  final int availableQuantity;
  final DeviceStatus status;
  final String? qrCode; // Base64 encoded QR code
  final String? createdBy;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Device({
    required this.id,
    required this.deviceId,
    required this.modelType,
    this.description,
    this.manufacturer,
    this.serialNumber,
    required this.totalQuantity,
    required this.availableQuantity,
    this.status = DeviceStatus.available,
    this.qrCode,
    this.createdBy,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Check if device is available for allocation
  bool get isAvailableForAllocation =>
      status.isAvailable && availableQuantity > 0;

  /// Get allocated quantity
  int get allocatedQuantity => totalQuantity - availableQuantity;

  /// Get allocation percentage
  double get allocationPercentage {
    if (totalQuantity == 0) return 0;
    return (allocatedQuantity / totalQuantity) * 100;
  }

  /// Create a copy with updated fields
  Device copyWith({
    String? id,
    String? deviceId,
    String? modelType,
    String? description,
    String? manufacturer,
    String? serialNumber,
    int? totalQuantity,
    int? availableQuantity,
    DeviceStatus? status,
    String? qrCode,
    String? createdBy,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Device(
      id: id ?? this.id,
      deviceId: deviceId ?? this.deviceId,
      modelType: modelType ?? this.modelType,
      description: description ?? this.description,
      manufacturer: manufacturer ?? this.manufacturer,
      serialNumber: serialNumber ?? this.serialNumber,
      totalQuantity: totalQuantity ?? this.totalQuantity,
      availableQuantity: availableQuantity ?? this.availableQuantity,
      status: status ?? this.status,
      qrCode: qrCode ?? this.qrCode,
      createdBy: createdBy ?? this.createdBy,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        deviceId,
        modelType,
        description,
        manufacturer,
        serialNumber,
        totalQuantity,
        availableQuantity,
        status,
        qrCode,
        createdBy,
        createdAt,
        updatedAt,
      ];
}
