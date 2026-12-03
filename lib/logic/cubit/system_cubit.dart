import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:logger/logger.dart';
import 'package:matrix_sphere/data/repositories/system_repository.dart';
import 'package:matrix_sphere/logic/cubit/system_state.dart';
import 'package:matrix_sphere/models/system_overview_model.dart';

class SystemCubit extends Cubit<SystemState> {
  final SystemRepository _repository;
  final Logger _logger = Logger();

  SystemCubit({
    SystemRepository? repository,
    SystemActorScope initialScope = SystemActorScope.matrixSphere,
  })  : _repository = repository ?? SystemRepository(),
        super(
          SystemState(
            actorScope: initialScope,
            data: SystemDashboardData(
              activeUsersToday: 0,
              activeSellers: 0,
              crashFreeRate: 0,
              unresolvedCrashCount: 0,
              pendingApprovals: [],
              sellerViolations: [],
              matrixSphereAttendances: [],
              sellerWorkerAttendances: [],
            ),
          ),
        );

  Future<void> loadSystemData({
    SystemActorScope? scope,
    String? sellerId,
  }) async {
    final targetScope = scope ?? state.actorScope;
    emit(
      state.copyWith(
        status: SystemStatus.loading,
        actorScope: targetScope,
        clearError: true,
      ),
    );

    try {
      final dashboard = await _repository.watchSystemDashboard(
        scope: targetScope,
        sellerId: sellerId,
      ).first;

      emit(
        state.copyWith(
          status: SystemStatus.loaded,
          actorScope: targetScope,
          data: dashboard, clearError: false,
        ),
      );
    } catch (e, stackTrace) {
      _logger.e('Gagal memuat SystemCubit', error: e, stackTrace: stackTrace);
      emit(
        state.copyWith(
          status: SystemStatus.error,
          errorMessage: 'Gagal memuat data sistem: $e', clearError: false,
        ),
      );
    }
  }

  Future<void> processApproval(String approvalId, bool isApproved) async {
    final currentData = state.data;

    emit(state.copyWith(status: SystemStatus.updating, clearError: true));

    try {
      await _repository.setApprovalDecision(
        approvalId: approvalId,
        isApproved: isApproved,
      );

      final updatedApprovals = currentData.pendingApprovals
          .where((item) => item.id != approvalId)
          .toList();

      emit(
        state.copyWith(
          status: SystemStatus.loaded,
          data: SystemDashboardData(
            activeUsersToday: currentData.activeUsersToday,
            activeSellers: currentData.activeSellers,
            crashFreeRate: currentData.crashFreeRate,
            unresolvedCrashCount: currentData.unresolvedCrashCount,
            pendingApprovals: updatedApprovals,
            sellerViolations: currentData.sellerViolations,
            matrixSphereAttendances: currentData.matrixSphereAttendances,
            sellerWorkerAttendances: currentData.sellerWorkerAttendances,
          ), clearError: false,
        ),
      );
      _logger.i('Approval $approvalId diproses: approved=$isApproved');
    } catch (e, stackTrace) {
      _logger.e('Gagal memproses approval', error: e, stackTrace: stackTrace);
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
    final currentData = state.data;

    emit(state.copyWith(status: SystemStatus.updating, clearError: true));

    try {
      await _repository.resolveViolation(violationId);

      final updatedViolations = currentData.sellerViolations.map((v) {
        if (v.id != violationId) return v;
        return SellerViolationItem(
          id: v.id,
          sellerId: v.sellerId,
          sellerName: v.sellerName,
          violationType: v.violationType,
          severity: v.severity,
          isResolved: true,
          reportedAt: v.reportedAt,
        );
      }).toList();

      emit(
        state.copyWith(
          status: SystemStatus.loaded,
          data: SystemDashboardData(
            activeUsersToday: currentData.activeUsersToday,
            activeSellers: currentData.activeSellers,
            crashFreeRate: currentData.crashFreeRate,
            unresolvedCrashCount: currentData.unresolvedCrashCount,
            pendingApprovals: currentData.pendingApprovals,
            sellerViolations: updatedViolations,
            matrixSphereAttendances: currentData.matrixSphereAttendances,
            sellerWorkerAttendances: currentData.sellerWorkerAttendances,
          ), clearError: false,
        ),
      );
      _logger.i('Pelanggaran $violationId ditandai selesai');
    } catch (e, stackTrace) {
      _logger.e('Gagal menindak pelanggaran', error: e, stackTrace: stackTrace);
      emit(
        state.copyWith(
          status: SystemStatus.error,
          errorMessage: 'Gagal menindak pelanggaran: $e', clearError: false,
        ),
      );
    }
  }
}