import 'package:flutter/material.dart';
import 'package:matrix_sphere/models/system_overview_model.dart';
import 'package:matrix_sphere/ui/screens/systems/widgets/system_activity_list_section.dart';
import 'package:matrix_sphere/ui/screens/systems/widgets/system_metrics_section.dart';


class SystemAppBody extends StatelessWidget {
  final SystemDashboardData data;
  final bool isMatrixSphereAdmin;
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
    required this.sortOrder,
    required this.onSortChanged,
    this.onProcessApproval,
    this.onResolveViolation,
    this.onOpenCrashlyticsDetail,
    this.onOpenAnalyticsDetail,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SystemMetricsSection(
          data: data,
          onOpenAnalyticsDetail: onOpenAnalyticsDetail,
          onOpenCrashlyticsDetail: onOpenCrashlyticsDetail,
        ),
        const Divider(height: 28),
        SystemActivityListSection(
          data: data,
          isMatrixSphereAdmin: isMatrixSphereAdmin,
          sortOrder: sortOrder,
          onSortChanged: onSortChanged,
          onProcessApproval: onProcessApproval,
          onResolveViolation: onResolveViolation,
        ),
      ],
    );
  }
}