import 'package:flutter/material.dart';

enum SellerRiskLevel { normal, warning, critical }

enum SellerViolationType {
  policyViolation,
  unhandledComplaint,
  ratingDrop,
  lateFulfillment,
}

enum SellerActionStatus { open, warned, suspended, escalated }

@immutable
class SellerWatchRecord {
  final String id;
  final String sellerId;
  final String sellerName;
  final String storeName;
  final double currentRating;
  final double previousRating;
  final int unhandledComplaints;
  final int oldestComplaintHours;
  final int violationCount30d;
  final SellerViolationType primaryViolation;
  final SellerRiskLevel riskLevel;
  final SellerActionStatus actionStatus;
  final String notes;
  final DateTime updatedAt;

  const SellerWatchRecord({
    required this.id,
    required this.sellerId,
    required this.sellerName,
    required this.storeName,
    required this.currentRating,
    required this.previousRating,
    required this.unhandledComplaints,
    required this.oldestComplaintHours,
    required this.violationCount30d,
    required this.primaryViolation,
    required this.riskLevel,
    required this.actionStatus,
    required this.notes,
    required this.updatedAt,
  });

  double get ratingDelta => currentRating - previousRating;

  int get riskScore {
    final ratingPenalty = ratingDelta < 0 ? (ratingDelta.abs() * 25).round() : 0;
    final complaintPenalty = unhandledComplaints * 12;
    final overduePenalty = oldestComplaintHours > 24 ? 15 : 0;
    final violationPenalty = violationCount30d * 10;
    return (ratingPenalty + complaintPenalty + overduePenalty + violationPenalty)
        .clamp(0, 100);
  }

  SellerWatchRecord copyWith({
    String? id,
    String? sellerId,
    String? sellerName,
    String? storeName,
    double? currentRating,
    double? previousRating,
    int? unhandledComplaints,
    int? oldestComplaintHours,
    int? violationCount30d,
    SellerViolationType? primaryViolation,
    SellerRiskLevel? riskLevel,
    SellerActionStatus? actionStatus,
    String? notes,
    DateTime? updatedAt,
  }) {
    return SellerWatchRecord(
      id: id ?? this.id,
      sellerId: sellerId ?? this.sellerId,
      sellerName: sellerName ?? this.sellerName,
      storeName: storeName ?? this.storeName,
      currentRating: currentRating ?? this.currentRating,
      previousRating: previousRating ?? this.previousRating,
      unhandledComplaints: unhandledComplaints ?? this.unhandledComplaints,
      oldestComplaintHours: oldestComplaintHours ?? this.oldestComplaintHours,
      violationCount30d: violationCount30d ?? this.violationCount30d,
      primaryViolation: primaryViolation ?? this.primaryViolation,
      riskLevel: riskLevel ?? this.riskLevel,
      actionStatus: actionStatus ?? this.actionStatus,
      notes: notes ?? this.notes,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

abstract final class SystemSeed {
  static List<SellerWatchRecord> sellerWatchlist() {
    final now = DateTime.now();
    return [
      SellerWatchRecord(
        id: 'SYS-001',
        sellerId: 'SLR-104',
        sellerName: 'Raka Pratama',
        storeName: 'Berkah Jaya Mart',
        currentRating: 3.4,
        previousRating: 4.7,
        unhandledComplaints: 6,
        oldestComplaintHours: 54,
        violationCount30d: 3,
        primaryViolation: SellerViolationType.ratingDrop,
        riskLevel: SellerRiskLevel.critical,
        actionStatus: SellerActionStatus.escalated,
        notes: 'Rating turun 1.3 poin; 6 komplain belum dibalas > 2 hari.',
        updatedAt: now.subtract(const Duration(minutes: 25)),
      ),
      SellerWatchRecord(
        id: 'SYS-002',
        sellerId: 'SLR-219',
        sellerName: 'Siti Aminah',
        storeName: 'Dapur Kue Nusantara',
        currentRating: 4.1,
        previousRating: 4.6,
        unhandledComplaints: 3,
        oldestComplaintHours: 31,
        violationCount30d: 2,
        primaryViolation: SellerViolationType.unhandledComplaint,
        riskLevel: SellerRiskLevel.warning,
        actionStatus: SellerActionStatus.warned,
        notes: 'Komplain kemasan rusak melewati SLA 24 jam saat live batch.',
        updatedAt: now.subtract(const Duration(hours: 2)),
      ),
      SellerWatchRecord(
        id: 'SYS-003',
        sellerId: 'SLR-308',
        sellerName: 'Hendra Wijaya',
        storeName: 'Sentra Gadget Cianjur',
        currentRating: 3.9,
        previousRating: 4.2,
        unhandledComplaints: 1,
        oldestComplaintHours: 14,
        violationCount30d: 2,
        primaryViolation: SellerViolationType.policyViolation,
        riskLevel: SellerRiskLevel.warning,
        actionStatus: SellerActionStatus.open,
        notes: 'Terdeteksi klaim diskon ganda di luar kampanye resmi.',
        updatedAt: now.subtract(const Duration(hours: 6)),
      ),
      SellerWatchRecord(
        id: 'SYS-004',
        sellerId: 'SLR-412',
        sellerName: 'Nadia Putri',
        storeName: 'Rumahonline Supply',
        currentRating: 4.8,
        previousRating: 4.8,
        unhandledComplaints: 0,
        oldestComplaintHours: 0,
        violationCount30d: 0,
        primaryViolation: SellerViolationType.lateFulfillment,
        riskLevel: SellerRiskLevel.normal,
        actionStatus: SellerActionStatus.open,
        notes: 'Performa stabil; dalam pemantauan rutin.',
        updatedAt: now.subtract(const Duration(hours: 12)),
      ),
    ];
  }
}
