enum SystemActorScope {
  matrixSphere, // Admin / Manajemen Matrix Sphere
  seller, // Pemilik / Admin Seller
}

class ApprovalItem {
  final String id;
  final String title;
  final String requesterName;
  final String category;
  final String status;
  final DateTime createdAt;

  const ApprovalItem({
    required this.id,
    required this.title,
    required this.requesterName,
    required this.category,
    required this.status,
    required this.createdAt,
  });
}

class SellerViolationItem {
  final String id;
  final String sellerId;
  final String sellerName;
  final String violationType;
  final String severity;
  final bool isResolved;
  final DateTime reportedAt;

  const SellerViolationItem({
    required this.id,
    required this.sellerId,
    required this.sellerName,
    required this.violationType,
    required this.severity,
    required this.isResolved,
    required this.reportedAt,
  });

  SellerViolationItem copyWith({
    String? id,
    String? sellerId,
    String? sellerName,
    String? violationType,
    String? severity,
    bool? isResolved,
    DateTime? reportedAt,
  }) {
    return SellerViolationItem(
      id: id ?? this.id,
      sellerId: sellerId ?? this.sellerId,
      sellerName: sellerName ?? this.sellerName,
      violationType: violationType ?? this.violationType,
      severity: severity ?? this.severity,
      isResolved: isResolved ?? this.isResolved,
      reportedAt: reportedAt ?? this.reportedAt,
    );
  }
}

class WorkerAttendanceItem {
  final String id;
  final String workerName;
  final String roleLabel;
  final String employerScope;
  final String status;
  final String checkInTime;

  const WorkerAttendanceItem({
    required this.id,
    required this.workerName,
    required this.roleLabel,
    required this.employerScope,
    required this.status,
    required this.checkInTime,
  });
}

class SystemDashboardData {
  // Analytics & Crashlytics
  final int activeUsersToday;
  final int activeSellers;
  final double crashFreeRate;
  final int unresolvedCrashCount;

  // Operasional
  final List<ApprovalItem> pendingApprovals;
  final List<SellerViolationItem> sellerViolations;
  final List<WorkerAttendanceItem> matrixSphereAttendances;
  final List<WorkerAttendanceItem> sellerWorkerAttendances;

  const SystemDashboardData({
    required this.activeUsersToday,
    required this.activeSellers,
    required this.crashFreeRate,
    required this.unresolvedCrashCount,
    required this.pendingApprovals,
    required this.sellerViolations,
    required this.matrixSphereAttendances,
    required this.sellerWorkerAttendances,
  });

  SystemDashboardData copyWith({
    int? activeUsersToday,
    int? activeSellers,
    double? crashFreeRate,
    int? unresolvedCrashCount,
    List<ApprovalItem>? pendingApprovals,
    List<SellerViolationItem>? sellerViolations,
    List<WorkerAttendanceItem>? matrixSphereAttendances,
    List<WorkerAttendanceItem>? sellerWorkerAttendances,
  }) {
    return SystemDashboardData(
      activeUsersToday: activeUsersToday ?? this.activeUsersToday,
      activeSellers: activeSellers ?? this.activeSellers,
      crashFreeRate: crashFreeRate ?? this.crashFreeRate,
      unresolvedCrashCount: unresolvedCrashCount ?? this.unresolvedCrashCount,
      pendingApprovals: pendingApprovals ?? this.pendingApprovals,
      sellerViolations: sellerViolations ?? this.sellerViolations,
      matrixSphereAttendances:
          matrixSphereAttendances ?? this.matrixSphereAttendances,
      sellerWorkerAttendances:
          sellerWorkerAttendances ?? this.sellerWorkerAttendances,
    );
  }
}
