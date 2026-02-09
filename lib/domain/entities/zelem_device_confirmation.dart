import 'package:equatable/equatable.dart';

/// ZELEM Device Confirmation entity - Per-device verification
class ZelemDeviceConfirmation extends Equatable {
  final String id;
  final String responseId;
  final String deviceId;
  final String? departmentId; // FK to departments table
  final int expectedQuantity;
  final int confirmedQuantity;
  final String? discrepancyNotes;
  final double discrepancyPercentage;
  final bool isMajorDiscrepancy;
  final DateTime createdAt;
  final DateTime updatedAt;

  const ZelemDeviceConfirmation({
    required this.id,
    required this.responseId,
    required this.deviceId,
    this.departmentId,
    required this.expectedQuantity,
    required this.confirmedQuantity,
    this.discrepancyNotes,
    required this.discrepancyPercentage,
    required this.isMajorDiscrepancy,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Check if quantities match
  bool get hasDiscrepancy => expectedQuantity != confirmedQuantity;

  /// Get absolute difference
  int get discrepancyAmount => (expectedQuantity - confirmedQuantity).abs();

  /// Check if surplus (more than expected)
  bool get isSurplus => confirmedQuantity > expectedQuantity;

  /// Check if shortage (less than expected)
  bool get isShortage => confirmedQuantity < expectedQuantity;

  @override
  List<Object?> get props => [
        id,
        responseId,
        deviceId,
        departmentId,
        expectedQuantity,
        confirmedQuantity,
        discrepancyNotes,
        discrepancyPercentage,
        isMajorDiscrepancy,
        createdAt,
        updatedAt,
      ];

  ZelemDeviceConfirmation copyWith({
    String? id,
    String? responseId,
    String? deviceId,
    String? departmentId,
    int? expectedQuantity,
    int? confirmedQuantity,
    String? discrepancyNotes,
    double? discrepancyPercentage,
    bool? isMajorDiscrepancy,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ZelemDeviceConfirmation(
      id: id ?? this.id,
      responseId: responseId ?? this.responseId,
      deviceId: deviceId ?? this.deviceId,
      departmentId: departmentId ?? this.departmentId,
      expectedQuantity: expectedQuantity ?? this.expectedQuantity,
      confirmedQuantity: confirmedQuantity ?? this.confirmedQuantity,
      discrepancyNotes: discrepancyNotes ?? this.discrepancyNotes,
      discrepancyPercentage:
          discrepancyPercentage ?? this.discrepancyPercentage,
      isMajorDiscrepancy: isMajorDiscrepancy ?? this.isMajorDiscrepancy,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
