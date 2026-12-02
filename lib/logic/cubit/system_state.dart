import 'package:matrix_sphere/models/system_overview_model.dart';

enum SystemStatus { initial, loading, loaded, submitting, error, updating }

class SystemState {
  final SystemStatus status;
  final SystemActorScope actorScope;
  final String? currentSellerId;
  final SystemDashboardData data;
  final String attendanceFilter; // 'Semua', 'Matrix Sphere', 'Seller'
  final String? errorMessage;
  final String? actionMessage;

  const SystemState({
    this.status = SystemStatus.initial,
    this.actorScope = SystemActorScope.matrixSphere,
    this.currentSellerId,
    required this.data,
    this.attendanceFilter = 'Semua',
    this.errorMessage,
    this.actionMessage,
  });

  factory SystemState.initial({
    SystemActorScope actorScope = SystemActorScope.matrixSphere,
    String? currentSellerId,
  }) {
    return SystemState(
      status: SystemStatus.initial,
      actorScope: actorScope,
      currentSellerId: currentSellerId,
      attendanceFilter: actorScope == SystemActorScope.seller
          ? 'Seller'
          : 'Semua',
      data: SystemDashboardData(
        activeUsersToday: 0,
        activeSellers: 0,
        crashFreeRate: 100.0,
        unresolvedCrashCount: 0,
        pendingApprovals: const [],
        sellerViolations: const [],
        matrixSphereAttendances: const [],
        sellerWorkerAttendances: const [],
      ),
    );
  }

  SystemState copyWith({
    SystemStatus? status,
    SystemActorScope? actorScope,
    String? currentSellerId,
    SystemDashboardData? data,
    String? attendanceFilter,
    String? errorMessage,
    bool clearErrorMessage = false,
    String? actionMessage,
    bool clearActionMessage = false,
    required bool clearError,
  }) {
    return SystemState(
      status: status ?? this.status,
      actorScope: actorScope ?? this.actorScope,
      currentSellerId: currentSellerId ?? this.currentSellerId,
      data: data ?? this.data,
      attendanceFilter: attendanceFilter ?? this.attendanceFilter,
      errorMessage: clearErrorMessage
          ? null
          : (errorMessage ?? this.errorMessage),
      actionMessage: clearActionMessage
          ? null
          : (actionMessage ?? this.actionMessage),
    );
  }
}
