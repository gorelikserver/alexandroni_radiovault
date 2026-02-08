import 'package:equatable/equatable.dart';

/// ZELEM Response entity - User's response to a campaign
class ZelemResponse extends Equatable {
  final String id;
  final String campaignId;
  final String userId;
  final String? signatureId;
  final DateTime? completedAt;
  final String department;
  final int totalDiscrepancies;
  final bool hasMajorDiscrepancies;
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;

  const ZelemResponse({
    required this.id,
    required this.campaignId,
    required this.userId,
    this.signatureId,
    this.completedAt,
    required this.department,
    required this.totalDiscrepancies,
    required this.hasMajorDiscrepancies,
    this.notes,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Check if response is completed
  bool get isCompleted => completedAt != null;

  /// Check if response is pending
  bool get isPending => completedAt == null;

  /// Check if response has signature
  bool get hasSigned => signatureId != null;

  @override
  List<Object?> get props => [
        id,
        campaignId,
        userId,
        signatureId,
        completedAt,
        department,
        totalDiscrepancies,
        hasMajorDiscrepancies,
        notes,
        createdAt,
        updatedAt,
      ];

  ZelemResponse copyWith({
    String? id,
    String? campaignId,
    String? userId,
    String? signatureId,
    DateTime? completedAt,
    String? department,
    int? totalDiscrepancies,
    bool? hasMajorDiscrepancies,
    String? notes,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ZelemResponse(
      id: id ?? this.id,
      campaignId: campaignId ?? this.campaignId,
      userId: userId ?? this.userId,
      signatureId: signatureId ?? this.signatureId,
      completedAt: completedAt ?? this.completedAt,
      department: department ?? this.department,
      totalDiscrepancies: totalDiscrepancies ?? this.totalDiscrepancies,
      hasMajorDiscrepancies:
          hasMajorDiscrepancies ?? this.hasMajorDiscrepancies,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
