import 'package:flutter/material.dart';
import 'package:matrix_sphere/models/system_overview_model.dart';
import 'package:matrix_sphere/ui/screens/systems/widgets/system_activity_list_section.dart';
import 'package:matrix_sphere/ui/screens/systems/widgets/system_app_bar.dart';
import 'package:matrix_sphere/ui/screens/systems/widgets/system_app_body.dart';
import 'package:matrix_sphere/ui/screens/systems/widgets/system_app_end_drawer.dart';
import 'package:matrix_sphere/ui/screens/systems/widgets/system_app_main_drawer.dart';

class SystemScreen extends StatefulWidget {
  final SystemActorScope actorScope;
  final String? currentSellerId;
  final SystemDashboardData? initialData;
  final Future<void> Function(String approvalId, bool isApproved)?
  onProcessApproval;
  final Future<void> Function(String violationId)? onResolveViolation;
  final VoidCallback? onOpenCrashlyticsDetail;
  final VoidCallback? onOpenAnalyticsDetail;

  const SystemScreen({
    super.key,
    this.actorScope = SystemActorScope.matrixSphere,
    this.currentSellerId,
    this.initialData,
    this.onProcessApproval,
    this.onResolveViolation,
    this.onOpenCrashlyticsDetail,
    this.onOpenAnalyticsDetail,
  });

  @override
  State<SystemScreen> createState() => _SystemScreenState();
}

class _SystemScreenState extends State<SystemScreen> {
  late SystemDashboardData _data;
  SystemSortOrder _sortOrder = SystemSortOrder.az;

  @override
  void initState() {
    super.initState();
    _data = widget.initialData ?? _sampleData();
  }

  @override
  void didUpdateWidget(covariant SystemScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialData != null &&
        widget.initialData != oldWidget.initialData) {
      _data = widget.initialData!;
    }
  }

  SystemDashboardData _sampleData() {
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
        ApprovalItem(
          id: 'apr_02',
          title: 'Pengajuan Lembur Teknisi Lapangan',
          requesterName: 'Rina Marlina',
          category: 'Pekerja Matrix Sphere',
          status: 'pending',
          createdAt: DateTime.now().subtract(const Duration(hours: 5)),
        ),
      ],
      sellerViolations: [
        SellerViolationItem(
          id: 'vio_01',
          sellerId: 'sel_102',
          sellerName: 'CV Sumber Teknik',
          violationType: 'Keterlambatan pengiriman berulang (>3x)',
          severity: 'sedang',
          isResolved: false,
          reportedAt: DateTime.now().subtract(const Duration(days: 1)),
        ),
        SellerViolationItem(
          id: 'vio_02',
          sellerId: 'sel_089',
          sellerName: 'Toko Elektrik Nusantara',
          violationType: 'Manipulasi stok produk promo',
          severity: 'berat',
          isResolved: false,
          reportedAt: DateTime.now().subtract(const Duration(days: 2)),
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
        WorkerAttendanceItem(
          id: 'att_ms_02',
          workerName: 'Siti Aminah',
          roleLabel: 'Admin Verifikator',
          employerScope: 'Matrix Sphere',
          status: 'Terlambat',
          checkInTime: '08:22 WIB',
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
        WorkerAttendanceItem(
          id: 'att_sl_02',
          workerName: 'Tono Prasetyo',
          roleLabel: 'Kurir Internal Seller',
          employerScope: 'Toko Elektrik Nusantara',
          status: 'Izin',
          checkInTime: '-',
        ),
      ],
    );
  }

  bool get _isMatrixSphereAdmin =>
      widget.actorScope == SystemActorScope.matrixSphere;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: SystemAppBar(isMatrixSphereAdmin: _isMatrixSphereAdmin),
      drawer: SystemAppMainDrawer(
        isMatrixSphereAdmin: _isMatrixSphereAdmin,
        currentSellerId: widget.currentSellerId,
        actorScope: widget.actorScope,
        onSelectSection: (int value) {},
      ),
      endDrawer: SystemAppEndDrawer(actorScope: widget.actorScope,),
      body: SystemAppBody(
        data: _data,
        isMatrixSphereAdmin: _isMatrixSphereAdmin,
        sortOrder: _sortOrder,
        onSortChanged: (order) => setState(() => _sortOrder = order),
        onProcessApproval: widget.onProcessApproval,
        onResolveViolation: widget.onResolveViolation,
        onOpenAnalyticsDetail: widget.onOpenAnalyticsDetail,
        onOpenCrashlyticsDetail: widget.onOpenCrashlyticsDetail,
      ),
    );
  }
}
