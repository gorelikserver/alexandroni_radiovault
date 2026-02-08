import '../../core/enums/device_status.dart';
import '../../domain/entities/device.dart';

/// Device data model with JSON serialization
class DeviceModel extends Device {
  const DeviceModel({
    required super.id,
    required super.deviceId,
    required super.modelType,
    super.description,
    super.manufacturer,
    super.serialNumber,
    super.purchaseDate,
    super.purchasePrice,
    required super.totalQuantity,
    required super.availableQuantity,
    super.minStockLevel,
    super.status,
    super.qrCode,
    super.createdBy,
    required super.createdAt,
    required super.updatedAt,
  });

  /// Create model from JSON
  factory DeviceModel.fromJson(Map<String, dynamic> json) {
    return DeviceModel(
      id: json['id'] as String,
      deviceId: json['device_id'] as String,
      modelType: json['model_type'] as String,
      description: json['description'] as String?,
      manufacturer: json['manufacturer'] as String?,
      serialNumber: json['serial_number'] as String?,
      purchaseDate: json['purchase_date'] != null
          ? DateTime.parse(json['purchase_date'] as String)
          : null,
      purchasePrice: json['purchase_price'] != null
          ? (json['purchase_price'] as num).toDouble()
          : null,
      totalQuantity: json['total_quantity'] as int,
      availableQuantity: json['available_quantity'] as int,
      minStockLevel: json['min_stock_level'] as int? ?? 0,
      status: json['status'] != null
          ? DeviceStatus.fromString(json['status'] as String)
          : DeviceStatus.available,
      qrCode: json['qr_code'] as String?,
      createdBy: json['created_by'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }

  /// Convert model to JSON
  Map<String, dynamic> toJson({bool forCreate = false}) {
    final json = <String, dynamic>{
      'device_id': deviceId,
      'model_type': modelType,
      'description': description,
      'manufacturer': manufacturer,
      'serial_number': serialNumber,
      'purchase_date': purchaseDate?.toIso8601String(),
      'purchase_price': purchasePrice,
      'total_quantity': totalQuantity,
      'available_quantity': availableQuantity,
      'min_stock_level': minStockLevel,
      'status': status.toJson(),
      'qr_code': qrCode,
      'created_by': createdBy,
    };

    // Only include these fields when not creating (they're auto-generated)
    if (!forCreate) {
      json['id'] = id;
      json['created_at'] = createdAt.toIso8601String();
      json['updated_at'] = updatedAt.toIso8601String();
    }

    return json;
  }

  /// Create model from entity
  factory DeviceModel.fromEntity(Device device) {
    return DeviceModel(
      id: device.id,
      deviceId: device.deviceId,
      modelType: device.modelType,
      description: device.description,
      manufacturer: device.manufacturer,
      serialNumber: device.serialNumber,
      purchaseDate: device.purchaseDate,
      purchasePrice: device.purchasePrice,
      totalQuantity: device.totalQuantity,
      availableQuantity: device.availableQuantity,
      minStockLevel: device.minStockLevel,
      status: device.status,
      qrCode: device.qrCode,
      createdBy: device.createdBy,
      createdAt: device.createdAt,
      updatedAt: device.updatedAt,
    );
  }

  /// Convert model to entity
  Device toEntity() => this;
}
