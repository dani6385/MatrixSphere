enum SystemActorScope {
  matrixSphere, // Admin / Manajemen Matrix Sphere
  seller,       // Pemilik / Admin Seller
}

class ApprovalItem {
  final String id;
  final String title;
  final String requesterName;
  final String category; // misal: 'Pendaftaran Seller', 'Izin Pekerja', 'Pencairan'
  final String status;   // 'pending', 'approved', 'rejected'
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
  final String severity; // 'ringan', 'sedang', 'berat'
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
}

class WorkerAttendanceItem {
  final String id;
  final String workerName;
  final String roleLabel;
  final String employerScope; // 'Matrix Sphere' atau nama Seller
  final String status;        // 'Hadir', 'Terlambat', 'Izin', 'Alpha'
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
  final double crashFreeRate; // contoh: 99.4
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
}