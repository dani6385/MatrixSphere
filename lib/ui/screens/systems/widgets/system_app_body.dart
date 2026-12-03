import 'package:flutter/material.dart';
import 'package:matrix_sphere/models/system_overview_model.dart';
import 'package:matrix_sphere/ui/screens/systems/widgets/seller_violation_section.dart';
import 'package:matrix_sphere/ui/screens/systems/widgets/system_activity_list_section.dart';
import 'package:matrix_sphere/ui/screens/systems/widgets/system_approval_section.dart';
import 'package:matrix_sphere/ui/screens/systems/widgets/system_metrics_section.dart';
import 'package:matrix_sphere/ui/screens/systems/widgets/worker_attendance_section.dart';

class SystemAppBody extends StatelessWidget {
  final SystemDashboardData data;
  final bool isMatrixSphereAdmin;
  final bool isUpdating;
  final int selectedSectionIndex;
  final SystemSortOrder sortOrder;
  final ValueChanged<SystemSortOrder> onSortChanged;
  final Future<void> Function(String approvalId, bool isApproved)?
  onProcessApproval;
  final Future<void> Function(String violationId)? onResolveViolation;
  final VoidCallback? onOpenCrashlyticsDetail;
  final VoidCallback? onOpenAnalyticsDetail;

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
  });

  List<T> _sortByTitle<T>(List<T> items, String Function(T) titleSelector) {
    final copy = List<T>.from(items);
    copy.sort((a, b) {
      final cmp = titleSelector(
        a,
      ).toLowerCase().compareTo(titleSelector(b).toLowerCase());
      return sortOrder == SystemSortOrder.az ? cmp : -cmp;
    });
    return copy;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sortedApprovals = _sortByTitle(data.pendingApprovals, (e) => e.title);
    final sortedViolations = _sortByTitle(
      data.sellerViolations,
      (e) => e.sellerName,
    );
    final combinedAttendances = _sortByTitle<WorkerAttendanceItem>(
      isMatrixSphereAdmin
          ? [...data.matrixSphereAttendances, ...data.sellerWorkerAttendances]
          : data.sellerWorkerAttendances,
      (e) => e.workerName,
    );
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return Stack(
      children: [
        ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(16, 16, 16, bottomInset + 100),
          children: [
            // 1. Analytics & Firebase Crashlytics
            SystemMetricsSection(
              data: data,
              onOpenAnalyticsDetail: onOpenAnalyticsDetail,
              onOpenCrashlyticsDetail: onOpenCrashlyticsDetail,
            ),
            const Divider(height: 28),

            // 2. Kontrol Urutan Global (A - Z / Z - A)
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Operasional & Aktivitas',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                DropdownButton<SystemSortOrder>(
                  value: sortOrder,
                  underline: const SizedBox.shrink(),
                  borderRadius: BorderRadius.circular(10),
                  items: SystemSortOrder.values
                      .map(
                        (order) => DropdownMenuItem<SystemSortOrder>(
                          value: order,
                          child: Text(
                            order.label,
                            style: const TextStyle(fontSize: 13),
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      onSortChanged(value);
                    }
                  },
                ),
              ],
            ),
            const SizedBox(height: 12),

            // 3. Section Approval
            Text(
              'Approval',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            SystemApprovalSection(
              approvals: sortedApprovals,
              onProcessApproval: onProcessApproval,
            ),
            const Divider(height: 24),

            // 4. Section Pelanggaran Seller (khusus peran Matrix Sphere)
            if (isMatrixSphereAdmin) ...[
              Text(
                'Pelanggaran Seller',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              SellerViolationSection(
                violations: sortedViolations,
                onResolveViolation: onResolveViolation,
              ),
              const Divider(height: 24),
            ],

            // 5. Section Absensi Pekerja (Matrix Sphere & Seller)
            Text(
              isMatrixSphereAdmin
                  ? 'Absensi Pekerja (Matrix Sphere & Seller)'
                  : 'Absensi Pekerja Seller',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            WorkerAttendanceSection(attendances: combinedAttendances),
          ],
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
