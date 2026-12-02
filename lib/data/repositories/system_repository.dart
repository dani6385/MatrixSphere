import 'package:logger/logger.dart';
import 'package:matrix_sphere/models/system_overview_model.dart';
import 'package:matrix_sphere/services/system_rtdb_service.dart';

class SystemRepository {
  final SystemRtdbService _rtdbService;
  final Logger _logger = Logger();

  SystemRepository({SystemRtdbService? rtdbService})
      : _rtdbService = rtdbService ?? SystemRtdbService();

  Stream<SystemDashboardData> watchSystemDashboard({
    required SystemActorScope scope,
    String? sellerId,
  }) {
    return _rtdbService.watchRootSystemData().map(
          (root) => _mapRootToDashboard(
            root: root,
            scope: scope,
            sellerId: sellerId,
          ),
        );
  }

  Future<SystemDashboardData> getSystemDashboard({
    required SystemActorScope scope,
    String? sellerId,
  }) async {
    try {
      final root = await _rtdbService.fetchRootSystemData();
      return _mapRootToDashboard(
        root: root,
        scope: scope,
        sellerId: sellerId,
      );
    } catch (e, stackTrace) {
      _logger.e(
        'Gagal membaca root RTDB di SystemRepository: $e',
        error: e,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  SystemDashboardData _mapRootToDashboard({
    required Map<String, dynamic> root,
    required SystemActorScope scope,
    String? sellerId,
  }) {
    final companyProfile = _asMap(root['company_profile']);
    final membersNode = _asMap(root['members']);
    final matrixMembersMap = _asMap(membersNode['matrix_member']);
    final sellerMembersMap = _asMap(membersNode['seller_member']);

    // Node system_overview opsional (atau fallback ke node root jika dipisah)
    final systemOverview = _asMap(root['system_overview']);
    final metrics = _asMap(systemOverview['metrics']);
    final crashlytics = _asMap(systemOverview['crashlytics']);

    final approvalsRaw = systemOverview['approvals'] ?? root['approvals'];
    final violationsRaw = systemOverview['violations'] ?? root['violations'];
    final attendancesRaw = systemOverview['attendances'] ?? root['attendances'];

    final approvals = _parseApprovals(approvalsRaw);
    final violations = _parseViolations(violationsRaw);

    // 1. Absensi Matrix Sphere: pakai node attendances jika ada,
    // jika belum ada otomatis bangun daftar pekerja dari members/matrix_member
    final parsedAttendances = _parseAttendances(attendancesRaw);
    final matrixAttendancesFromLog = parsedAttendances
        .where((item) => item.employerScope.toLowerCase() == 'matrix sphere')
        .toList();

    final matrixSphereAttendances = matrixAttendancesFromLog.isNotEmpty
        ? matrixAttendancesFromLog
        : _buildMemberFallbackAttendances(
            membersMap: matrixMembersMap,
            companyProfile: companyProfile,
            defaultScope: 'Matrix Sphere',
          );

    // 2. Absensi Pekerja Seller: dari node attendances atau members/seller_member
    final sellerAttendancesFromLog = parsedAttendances
        .where((item) => item.employerScope.toLowerCase() != 'matrix sphere')
        .toList();

    final allSellerAttendances = sellerAttendancesFromLog.isNotEmpty
        ? sellerAttendancesFromLog
        : _buildMemberFallbackAttendances(
            membersMap: sellerMembersMap,
            companyProfile: companyProfile,
            defaultScope: 'Seller',
          );

    final filteredSellerAttendances = (scope == SystemActorScope.seller &&
            sellerId != null &&
            sellerId.isNotEmpty)
        ? allSellerAttendances
            .where(
              (item) => item.employerScope
                  .toLowerCase()
                  .contains(sellerId.toLowerCase()),
            )
            .toList()
        : allSellerAttendances;

    final totalMembersCount =
        matrixMembersMap.length + sellerMembersMap.length;

    return SystemDashboardData(
      activeUsersToday: _toInt(
        metrics['activeUsersToday'],
        fallback: totalMembersCount,
      ),
      activeSellers: _toInt(
        metrics['activeSellers'],
        fallback: _asMap(root['sellers']).length,
      ),
      crashFreeRate: _toDouble(
        crashlytics['crashFreeRate'],
        fallback: 100.0,
      ),
      unresolvedCrashCount: _toInt(
        crashlytics['unresolvedCrashCount'],
        fallback: 0,
      ),
      pendingApprovals: approvals,
      sellerViolations: violations,
      matrixSphereAttendances: matrixSphereAttendances,
      sellerWorkerAttendances: filteredSellerAttendances,
    );
  }

  /// Membaca profil pekerja di `members/matrix_member` saat log absensi harian belum tercatat
  List<WorkerAttendanceItem> _buildMemberFallbackAttendances({
    required Map<String, dynamic> membersMap,
    required Map<String, dynamic> companyProfile,
    required String defaultScope,
  }) {
    final isAttendanceEnabled = companyProfile['isAttendanceEnabled'] != false;
    final workStart =
        (companyProfile['matrixSphereWorkStart'] ?? '07:00').toString();
    final workEnd =
        (companyProfile['matrixSphereWorkEnd'] ?? '16:00').toString();

    return membersMap.entries.map((entry) {
      final m = _asMap(entry.value);
      final name = (m['name'] ?? 'Tanpa Nama').toString();
      final role = (m['role'] ?? 'Staf / Karyawan').toString();
      final dept = (m['department'] ?? '').toString();
      final empId = (m['employeeId'] ?? '').toString();

      final roleLabel = [
        role,
        if (dept.isNotEmpty) dept,
        if (empId.isNotEmpty) empId,
      ].join(' • ');

      return WorkerAttendanceItem(
        id: entry.key.toString(),
        workerName: name,
        roleLabel: roleLabel,
        employerScope: (m['sellerName'] ?? defaultScope).toString(),
        status: isAttendanceEnabled ? 'Belum Absen' : 'Nonaktif',
        checkInTime: '$workStart - $workEnd',
      );
    }).toList();
  }

  Future<void> setApprovalDecision({
    required String approvalId,
    required bool isApproved,
  }) async {
    await _rtdbService.updateApprovalStatus(
      approvalId,
      isApproved ? 'approved' : 'rejected',
    );
  }

  Future<void> resolveViolation(String violationId) async {
    await _rtdbService.markViolationResolved(violationId);
  }

  List<ApprovalItem> _parseApprovals(dynamic node) {
    if (node is! Map) return const [];
    return node.entries.map((entry) {
      final map = _asMap(entry.value);
      final millis = _toInt(map['createdAtMs'], fallback: 0);
      return ApprovalItem(
        id: entry.key.toString(),
        title: (map['title'] ?? 'Pengajuan').toString(),
        requesterName: (map['requesterName'] ?? '-').toString(),
        category: (map['category'] ?? 'Umum').toString(),
        status: (map['status'] ?? 'pending').toString(),
        createdAt: millis > 0
            ? DateTime.fromMillisecondsSinceEpoch(millis)
            : DateTime.now(),
      );
    }).toList();
  }

  List<SellerViolationItem> _parseViolations(dynamic node) {
    if (node is! Map) return const [];
    return node.entries.map((entry) {
      final map = _asMap(entry.value);
      final millis = _toInt(map['reportedAtMs'], fallback: 0);
      return SellerViolationItem(
        id: entry.key.toString(),
        sellerId: (map['sellerId'] ?? '').toString(),
        sellerName: (map['sellerName'] ?? 'Seller').toString(),
        violationType: (map['violationType'] ?? 'Pelanggaran').toString(),
        severity: (map['severity'] ?? 'ringan').toString(),
        isResolved: map['isResolved'] == true,
        reportedAt: millis > 0
            ? DateTime.fromMillisecondsSinceEpoch(millis)
            : DateTime.now(),
      );
    }).toList();
  }

  List<WorkerAttendanceItem> _parseAttendances(dynamic node) {
    if (node is! Map) return const [];
    return node.entries.map((entry) {
      final map = _asMap(entry.value);
      return WorkerAttendanceItem(
        id: entry.key.toString(),
        workerName: (map['workerName'] ?? 'Pekerja').toString(),
        roleLabel: (map['roleLabel'] ?? 'Staff').toString(),
        employerScope: (map['employerScope'] ?? 'Matrix Sphere').toString(),
        status: (map['status'] ?? 'Hadir').toString(),
        checkInTime: (map['checkInTime'] ?? '-').toString(),
      );
    }).toList();
  }

  Map<String, dynamic> _asMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) {
      return value.map((k, v) => MapEntry(k.toString(), v));
    }
    return <String, dynamic>{};
  }

  int _toInt(dynamic value, {required int fallback}) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? fallback;
    return fallback;
  }

  double _toDouble(dynamic value, {required double fallback}) {
    if (value is double) return value;
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? fallback;
    return fallback;
  }
}