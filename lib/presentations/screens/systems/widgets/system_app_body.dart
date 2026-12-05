import 'package:flutter/material.dart';
import 'package:matrix_sphere/models/system_overview_model.dart';
import 'package:matrix_sphere/presentations/screens/systems/widgets/seller_violation_section.dart';
import 'package:matrix_sphere/presentations/screens/systems/widgets/system_activity_list_section.dart';
import 'package:matrix_sphere/presentations/screens/systems/widgets/system_approval_section.dart';
import 'package:matrix_sphere/presentations/screens/systems/widgets/system_metrics_section.dart';
import 'package:matrix_sphere/presentations/screens/systems/widgets/system_section_card.dart';
import 'package:matrix_sphere/presentations/screens/systems/widgets/worker_attendance_section.dart';

class SystemAppBody extends StatelessWidget {
  final SystemActorScope actorScope;
  final String? currentSellerId;
  final int selectedSectionIndex;
  final SystemSortOrder sortOrder;
  final ValueChanged<SystemSortOrder> onSortChanged;
  final VoidCallback? onOpenCrashlyticsDetail;
  final VoidCallback? onOpenAnalyticsDetail;
  final SystemDashboardData data;
  final bool isMatrixSphereAdmin;
  final bool isUpdating;
  final Future<void> Function(String approvalId, bool isApproved)?
      onProcessApproval;
  final Future<void> Function(String violationId)? onResolveViolation;

  const SystemAppBody({
    super.key,
    required this.data,
    required this.isMatrixSphereAdmin,
    this.isUpdating = false,
    this.selectedSectionIndex = 0,
    required this.sortOrder,
    required this.onSortChanged,
    this.onProcessApproval,
    this.onResolveViolation,
    this.onOpenCrashlyticsDetail,
    this.onOpenAnalyticsDetail,
    required this.actorScope,
    this.currentSellerId,
  });

  bool get _isAdminView =>
      isMatrixSphereAdmin && actorScope == SystemActorScope.matrixSphere;

  List<T> _sort<T>(List<T> items, String Function(T) selector) {
    final list = List<T>.of(items);
    list.sort((a, b) {
      final cmp = selector(a).toLowerCase().compareTo(selector(b).toLowerCase());
      return sortOrder == SystemSortOrder.az ? cmp : -cmp;
    });
    return list;
  }

  List<WorkerAttendanceItem> _buildAttendances() {
    final sellerList = (currentSellerId != null && currentSellerId!.isNotEmpty)
        ? data.sellerWorkerAttendances
            .where((e) => e.employerScope
                .toLowerCase()
                .contains(currentSellerId!.toLowerCase()))
            .toList()
        : data.sellerWorkerAttendances;

    final raw = _isAdminView
        ? [...data.matrixSphereAttendances, ...sellerList]
        : sellerList;

    return _sort(raw, (e) => e.workerName);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom + 104;

    final sections = <Widget>[
      SystemSectionCard(
        title: 'Ringkasan Sistem & Crashlytics',
        child: SystemMetricsSection(
          data: data,
          onOpenAnalyticsDetail: onOpenAnalyticsDetail,
          onOpenCrashlyticsDetail: onOpenCrashlyticsDetail,
        ),
      ),
      SystemSectionCard(
        title: 'Approval',
        trailing: _SortDropdown(
          value: sortOrder,
          onChanged: onSortChanged,
        ),
        child: SystemApprovalSection(
          approvals: _sort(data.pendingApprovals, (e) => e.title),
          onProcessApproval: onProcessApproval,
        ),
      ),
      if (_isAdminView)
        SystemSectionCard(
          title: 'Pelanggaran Seller',
          child: SellerViolationSection(
            violations: _sort(data.sellerViolations, (e) => e.sellerName),
            onResolveViolation: onResolveViolation,
          ),
        ),
      SystemSectionCard(
        title: _isAdminView
            ? 'Absensi Pekerja (Matrix Sphere & Seller)'
            : 'Absensi Pekerja Seller',
        child: WorkerAttendanceSection(attendances: _buildAttendances()),
      ),
    ];

    return Stack(
      children: [
        ListView.separated(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(16, 16, 16, bottomInset),
          itemCount: sections.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (_, index) => sections[index],
        ),
        if (isUpdating)
          const Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: LinearProgressIndicator(minHeight: 3),
          ),
      ],
    );
  }
}

class _SortDropdown extends StatelessWidget {
  final SystemSortOrder value;
  final ValueChanged<SystemSortOrder> onChanged;

  const _SortDropdown({
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return DropdownButton<SystemSortOrder>(
      value: value,
      isDense: true,
      underline: const SizedBox.shrink(),
      borderRadius: BorderRadius.circular(10),
      items: SystemSortOrder.values
          .map(
            (order) => DropdownMenuItem<SystemSortOrder>(
              value: order,
              child: Text(order.label, style: const TextStyle(fontSize: 13)),
            ),
          )
          .toList(),
      onChanged: (next) {
        if (next != null) onChanged(next);
      },
    );
  }
}