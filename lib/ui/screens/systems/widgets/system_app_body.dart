import 'package:flutter/material.dart';
import 'package:matrix_sphere/models/system_overview_model.dart';
import 'package:matrix_sphere/ui/screens/systems/widgets/seller_violation_section.dart';
import 'package:matrix_sphere/ui/screens/systems/widgets/system_activity_list_section.dart';
import 'package:matrix_sphere/ui/screens/systems/widgets/system_approval_section.dart';
import 'package:matrix_sphere/ui/screens/systems/widgets/system_metrics_section.dart';
import 'package:matrix_sphere/ui/screens/systems/widgets/worker_attendance_section.dart';

class SystemAppBody extends StatefulWidget {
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

  @override
  State<SystemAppBody> createState() => _SystemAppBodyState();
}

class _SystemAppBodyState extends State<SystemAppBody> {
  final ScrollController _scrollController = ScrollController();

  final GlobalKey _metricsKey = GlobalKey();
  final GlobalKey _approvalsKey = GlobalKey();
  final GlobalKey _violationsKey = GlobalKey();
  final GlobalKey _attendancesKey = GlobalKey();

  @override
  void didUpdateWidget(covariant SystemAppBody oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedSectionIndex != widget.selectedSectionIndex) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _scrollToSection(widget.selectedSectionIndex);
      });
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToSection(int index) {
    final targetContext = switch (index) {
      1 => _approvalsKey.currentContext,
      2 => _violationsKey.currentContext,
      3 => _attendancesKey.currentContext,
      _ => _metricsKey.currentContext,
    };

    if (targetContext != null && _scrollController.hasClients) {
      Scrollable.ensureVisible(
        targetContext,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
        alignment: 0.08,
      );
    }
  }

  List<T> _sortByTitle<T>(List<T> items, String Function(T) titleSelector) {
    final copy = List<T>.from(items);
    copy.sort((a, b) {
      final cmp = titleSelector(a)
          .toLowerCase()
          .compareTo(titleSelector(b).toLowerCase());
      return widget.sortOrder == SystemSortOrder.az ? cmp : -cmp;
    });
    return copy;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isAdminView =
        widget.isMatrixSphereAdmin && widget.actorScope == SystemActorScope.matrixSphere;

    final sortedApprovals =
        _sortByTitle(widget.data.pendingApprovals, (e) => e.title);
    final sortedViolations =
        _sortByTitle(widget.data.sellerViolations, (e) => e.sellerName);

    final sellerAttendances = (widget.currentSellerId != null &&
            widget.currentSellerId!.isNotEmpty)
        ? widget.data.sellerWorkerAttendances
            .where((e) => e.employerScope
                .toLowerCase()
                .contains(widget.currentSellerId!.toLowerCase()))
            .toList()
        : widget.data.sellerWorkerAttendances;

    final combinedAttendances = _sortByTitle<WorkerAttendanceItem>(
      isAdminView
          ? [...widget.data.matrixSphereAttendances, ...sellerAttendances]
          : sellerAttendances,
      (e) => e.workerName,
    );

    final bottomInset = MediaQuery.paddingOf(context).bottom + 104;

    return Stack(
      children: [
        ListView(
          controller: _scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(16, 16, 16, bottomInset),
          children: [
            // 1. Analytics & Firebase Crashlytics
            KeyedSubtree(
              key: _metricsKey,
              child: SystemMetricsSection(
                data: widget.data,
                onOpenAnalyticsDetail: widget.onOpenAnalyticsDetail,
                onOpenCrashlyticsDetail: widget.onOpenCrashlyticsDetail,
              ),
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
                  value: widget.sortOrder,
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
                      widget.onSortChanged(value);
                    }
                  },
                ),
              ],
            ),
            const SizedBox(height: 12),

            // 3. Section Approval
            KeyedSubtree(
              key: _approvalsKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Approval',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SystemApprovalSection(
                    approvals: sortedApprovals,
                    onProcessApproval: widget.onProcessApproval,
                  ),
                ],
              ),
            ),
            const Divider(height: 24),

            // 4. Section Pelanggaran Seller (khusus peran Matrix Sphere)
            if (isAdminView) ...[
              KeyedSubtree(
                key: _violationsKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Pelanggaran Seller',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SellerViolationSection(
                      violations: sortedViolations,
                      onResolveViolation: widget.onResolveViolation,
                    ),
                  ],
                ),
              ),
              const Divider(height: 24),
            ],

            // 5. Section Absensi Pekerja (Matrix Sphere & Seller)
            KeyedSubtree(
              key: _attendancesKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isAdminView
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
            ),
          ],
        ),
        if (widget.isUpdating)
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