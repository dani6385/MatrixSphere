import 'package:flutter/material.dart';
import 'package:matrix_sphere/models/system_overview_model.dart';

class SystemScreen extends StatefulWidget {
  final SystemActorScope actorScope;
  final String? currentSellerId;
  final SystemDashboardData? initialData;
  final Future<void> Function(String approvalId, bool isApproved)? onProcessApproval;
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
  String _attendanceFilter = 'Semua'; // 'Semua', 'Matrix Sphere', 'Seller'

  @override
  void initState() {
    super.initState();
    _data = widget.initialData ?? _sampleData();
    if (widget.actorScope == SystemActorScope.seller) {
      _attendanceFilter = 'Seller';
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
    final tabs = <Tab>[
      const Tab(icon: Icon(Icons.analytics_outlined), text: 'Monitoring'),
      const Tab(icon: Icon(Icons.fact_check_outlined), text: 'Approval'),
      if (_isMatrixSphereAdmin)
        const Tab(icon: Icon(Icons.gavel_outlined), text: 'Pelanggaran'),
      const Tab(icon: Icon(Icons.badge_outlined), text: 'Absensi'),
    ];

    final tabViews = <Widget>[
      _buildMonitoringTab(context),
      _buildApprovalTab(context),
      if (_isMatrixSphereAdmin) _buildViolationTab(context),
      _buildAttendanceTab(context),
    ];

    return DefaultTabController(
      length: tabs.length,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            _isMatrixSphereAdmin
                ? 'System & Monitoring'
                : 'Sistem Operasional Seller',
          ),
          bottom: TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: tabs,
          ),
        ),
        body: TabBarView(children: tabViews),
      ),
    );
  }

  // TAB 1: ANALYTICS & CRASHLYTICS
  Widget _buildMonitoringTab(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'Analytics Sistem',
          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _MetricCard(
                title: 'Pengguna Aktif',
                value: '${_data.activeUsersToday}',
                subtitle: 'Hari ini',
                icon: Icons.people_outline,
                color: Colors.blue,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _MetricCard(
                title: 'Seller Aktif',
                value: '${_data.activeSellers}',
                subtitle: 'Terverifikasi',
                icon: Icons.storefront_outlined,
                color: Colors.teal,
              ),
            ),
          ],
        ),
        if (widget.onOpenAnalyticsDetail != null) ...[
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: widget.onOpenAnalyticsDetail,
              icon: const Icon(Icons.open_in_new, size: 18),
              label: const Text('Buka Laporan Analytics Lengkap'),
            ),
          ),
        ],
        const Divider(height: 28),
        Text(
          'Firebase Crashlytics',
          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _MetricCard(
                title: 'Crash-Free Users',
                value: '${_data.crashFreeRate}%',
                subtitle: '7 hari terakhir',
                icon: Icons.verified_outlined,
                color: Colors.green,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _MetricCard(
                title: 'Crash Belum Selesai',
                value: '${_data.unresolvedCrashCount}',
                subtitle: 'Perlu investigasi',
                icon: Icons.bug_report_outlined,
                color: _data.unresolvedCrashCount > 0 ? Colors.red : Colors.grey,
              ),
            ),
          ],
        ),
        if (widget.onOpenCrashlyticsDetail != null) ...[
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: widget.onOpenCrashlyticsDetail,
              icon: const Icon(Icons.open_in_new, size: 18),
              label: const Text('Lihat Stack Trace Crashlytics'),
            ),
          ),
        ],
      ],
    );
  }

  // TAB 2: APPROVAL
  Widget _buildApprovalTab(BuildContext context) {
    final items = _data.pendingApprovals;
    if (items.isEmpty) {
      return const Center(child: Text('Tidak ada antrean approval saat ini.'));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Chip(
                      label: Text(item.category, style: const TextStyle(fontSize: 11)),
                      visualDensity: VisualDensity.compact,
                    ),
                    const Spacer(),
                    Text(
                      item.status.toUpperCase(),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.orange,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  item.title,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
                const SizedBox(height: 4),
                Text('Pemohon: ${item.requesterName}'),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    OutlinedButton(
                      onPressed: () async {
                        await widget.onProcessApproval?.call(item.id, false);
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Menolak: ${item.title}')),
                        );
                      },
                      child: const Text('Tolak'),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: () async {
                        await widget.onProcessApproval?.call(item.id, true);
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Menyetujui: ${item.title}')),
                        );
                      },
                      child: const Text('Setujui'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // TAB 3: PELANGGARAN SELLER (KHUSUS MATRIX SPHERE)
  Widget _buildViolationTab(BuildContext context) {
    final violations = _data.sellerViolations;
    if (violations.isEmpty) {
      return const Center(child: Text('Tidak ada laporan pelanggaran seller.'));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: violations.length,
      itemBuilder: (context, index) {
        final v = violations[index];
        final severityColor = v.severity == 'berat'
            ? Colors.red
            : v.severity == 'sedang'
                ? Colors.orange
                : Colors.amber.shade800;

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: ListTile(
            contentPadding: const EdgeInsets.all(14),
            leading: CircleAvatar(
              backgroundColor: severityColor.withValues(alpha: 0.15),
              child: Icon(Icons.warning_amber_rounded, color: severityColor),
            ),
            title: Text(
              v.sellerName,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 4),
                Text(v.violationType),
                const SizedBox(height: 6),
                Text(
                  'Tingkat: ${v.severity.toUpperCase()}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: severityColor,
                  ),
                ),
              ],
            ),
            trailing: v.isResolved
                ? const Icon(Icons.check_circle, color: Colors.green)
                : TextButton(
                    onPressed: () async {
                      await widget.onResolveViolation?.call(v.id);
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Pelanggaran ${v.sellerName} ditindaklanjuti.')),
                      );
                    },
                    child: const Text('Tindak'),
                  ),
          ),
        );
      },
    );
  }

  // TAB 4: ABSENSI PEKERJA (MATRIX SPHERE & PEKERJA SELLER)
  Widget _buildAttendanceTab(BuildContext context) {
    final List<WorkerAttendanceItem> combined = [
      if (_attendanceFilter == 'Semua' || _attendanceFilter == 'Matrix Sphere')
        ..._data.matrixSphereAttendances,
      if (_attendanceFilter == 'Semua' || _attendanceFilter == 'Seller')
        ..._data.sellerWorkerAttendances,
    ];

    return Column(
      children: [
        if (_isMatrixSphereAdmin)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: ['Semua', 'Matrix Sphere', 'Seller'].map((filter) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(
                        filter == 'Seller' ? 'Pekerja Seller' : filter,
                      ),
                      selected: _attendanceFilter == filter,
                      onSelected: (_) => setState(() => _attendanceFilter = filter),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
        Expanded(
          child: combined.isEmpty
              ? const Center(child: Text('Belum ada data absensi hari ini.'))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: combined.length,
                  itemBuilder: (context, index) {
                    final att = combined[index];
                    final isPresent = att.status == 'Hadir';
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: ListTile(
                        leading: CircleAvatar(
                          child: Text(att.workerName.isNotEmpty ? att.workerName[0] : '?'),
                        ),
                        title: Text(
                          att.workerName,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text('${att.roleLabel} • ${att.employerScope}'),
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              att.status,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: isPresent ? Colors.green : Colors.orange,
                              ),
                            ),
                            Text(
                              att.checkInTime,
                              style: const TextStyle(fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color color;

  const _MetricCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color),
            const SizedBox(height: 10),
            Text(
              value,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 2),
            Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 12,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}