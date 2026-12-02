import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:logger/logger.dart';
import 'package:matrix_sphere/logic/cubit/system_state.dart';
import 'package:matrix_sphere/models/system_overview_model.dart';

class SystemCubit extends Cubit<SystemState> {
  final Logger _logger = Logger();

  SystemCubit({
    SystemActorScope actorScope = SystemActorScope.matrixSphere,
    String? currentSellerId, required SystemActorScope initialScope,
  }) : super(
         SystemState.initial(
           actorScope: actorScope,
           currentSellerId: currentSellerId,
         ),
       );

  Future<void> loadDashboard({SystemDashboardData? overrideData}) async {
    emit(
      state.copyWith(
        status: SystemStatus.loading,
        clearErrorMessage: true,
        clearActionMessage: true,
        clearError: false,
      ),
    );

    try {
      // Ganti bagian ini dengan pemanggilan repository / RTDB service Anda
      await Future<void>.delayed(const Duration(milliseconds: 250));
      final dashboardData = overrideData ?? _defaultDashboardData();

      emit(
        state.copyWith(
          status: SystemStatus.loaded,
          data: dashboardData,
          clearError: false,
        ),
      );
    } catch (e) {
      _logger.e('Gagal memuat data SystemCubit: $e');
      emit(
        state.copyWith(
          status: SystemStatus.error,
          errorMessage: 'Gagal memuat data sistem: $e',
          clearError: false,
        ),
      );
    }
  }

  void changeAttendanceFilter(String filter) {
    if (state.actorScope == SystemActorScope.seller) {
      emit(state.copyWith(attendanceFilter: 'Seller', clearError: false));
      return;
    }
    emit(state.copyWith(attendanceFilter: filter, clearError: false));
  }

  Future<void> processApproval(String approvalId, bool isApproved) async {
    emit(
      state.copyWith(
        status: SystemStatus.submitting,
        clearErrorMessage: true,
        clearActionMessage: true,
        clearError: false,
      ),
    );

    try {
      final updatedApprovals = state.data.pendingApprovals
          .where((item) => item.id != approvalId)
          .toList();

      final updatedData = SystemDashboardData(
        activeUsersToday: state.data.activeUsersToday,
        activeSellers: state.data.activeSellers,
        crashFreeRate: state.data.crashFreeRate,
        unresolvedCrashCount: state.data.unresolvedCrashCount,
        pendingApprovals: updatedApprovals,
        sellerViolations: state.data.sellerViolations,
        matrixSphereAttendances: state.data.matrixSphereAttendances,
        sellerWorkerAttendances: state.data.sellerWorkerAttendances,
      );

      emit(
        state.copyWith(
          status: SystemStatus.loaded,
          data: updatedData,
          actionMessage: isApproved
              ? 'Pengajuan berhasil disetujui.'
              : 'Pengajuan berhasil ditolak.',
          clearError: false,
        ),
      );
    } catch (e) {
      _logger.e('Gagal memproses approval $approvalId: $e');
      emit(
        state.copyWith(
          status: SystemStatus.error,
          errorMessage: 'Gagal memproses approval: $e',
          clearError: false,
        ),
      );
    }
  }

  Future<void> resolveViolation(String violationId) async {
    emit(
      state.copyWith(
        status: SystemStatus.submitting,
        clearErrorMessage: true,
        clearActionMessage: true,
        clearError: false,
      ),
    );

    try {
      final updatedViolations = state.data.sellerViolations.map((item) {
        if (item.id != violationId) return item;
        return SellerViolationItem(
          id: item.id,
          sellerId: item.sellerId,
          sellerName: item.sellerName,
          violationType: item.violationType,
          severity: item.severity,
          isResolved: true,
          reportedAt: item.reportedAt,
        );
      }).toList();

      final updatedData = SystemDashboardData(
        activeUsersToday: state.data.activeUsersToday,
        activeSellers: state.data.activeSellers,
        crashFreeRate: state.data.crashFreeRate,
        unresolvedCrashCount: state.data.unresolvedCrashCount,
        pendingApprovals: state.data.pendingApprovals,
        sellerViolations: updatedViolations,
        matrixSphereAttendances: state.data.matrixSphereAttendances,
        sellerWorkerAttendances: state.data.sellerWorkerAttendances,
      );

      emit(
        state.copyWith(
          status: SystemStatus.loaded,
          data: updatedData,
          actionMessage: 'Pelanggaran seller telah ditindaklanjuti.',
          clearError: false,
        ),
      );
    } catch (e) {
      _logger.e('Gagal menindak pelanggaran $violationId: $e');
      emit(
        state.copyWith(
          status: SystemStatus.error,
          errorMessage: 'Gagal menindak pelanggaran: $e',
          clearError: false,
        ),
      );
    }
  }

  SystemDashboardData _defaultDashboardData() {
    return SystemDashboardData(
      activeUsersToday: 1248,
      activeSellers: 86,
      crashFreeRate: 99.4,
      unresolvedCrashCount: 3,
      pendingApprovals: [
        ApprovalItem(
          id: 'apr_01',
          title: 'Verifikasi Toko Baru - Toko Maju Jaya',
          requesterName: 'Budi Santoso',
          category: 'Registrasi Seller',
          status: 'pending',
          createdAt: DateTime.now().subtract(const Duration(hours: 2)),
        ),
      ],
      sellerViolations: [
        SellerViolationItem(
          id: 'vio_01',
          sellerId: 'sel_102',
          sellerName: 'CV Sumber Teknik',
          violationType: 'Keterlambatan pengiriman berulang',
          severity: 'sedang',
          isResolved: false,
          reportedAt: DateTime.now().subtract(const Duration(days: 1)),
        ),
      ],
      matrixSphereAttendances: const [
        WorkerAttendanceItem(
          id: 'att_ms_01',
          workerName: 'Andi Wijaya',
          roleLabel: 'Supervisor Operasional',
          employerScope: 'Matrix Sphere',
          status: 'Hadir',
          checkInTime: '07:55 WIB',
        ),
      ],
      sellerWorkerAttendances: const [
        WorkerAttendanceItem(
          id: 'att_sl_01',
          workerName: 'Dedi Kurniawan',
          roleLabel: 'Staff Gudang Seller',
          employerScope: 'CV Sumber Teknik',
          status: 'Hadir',
          checkInTime: '08:00 WIB',
        ),
      ],
    );
  }

  void loadSystemData({required SystemActorScope scope, String? sellerId}) {}
}
