import 'package:flutter/material.dart';

import 'widgets/system_appbar.dart';
import 'widgets/system_body.dart';
import 'widgets/system_enddrawer.dart';
import 'widgets/system_main_drawer.dart';

class SystemScreen extends StatefulWidget {
  const SystemScreen({super.key});

  @override
  State<SystemScreen> createState() => _SystemScreenState();
}

class _SystemScreenState extends State<SystemScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  String _selectedModule = 'Semua';
  String _selectedStatus = 'Semua';

  final List<SystemCaseItem> _approvals = [
    const SystemCaseItem(
      id: 'apr-1',
      title: 'Verifikasi Toko: Berkah Jaya Mart',
      subtitle: 'Pengajuan akun seller baru & dokumen usaha',
      module: 'Seller Sphere',
      status: 'Pending',
      timestamp: '18 Des 2026 • 09:15',
    ),
    const SystemCaseItem(
      id: 'apr-2',
      title: 'Akses Router Node-04 (Wilayah Timur)',
      subtitle: 'Permintaan hak akses admin konfigurasi hotspot',
      module: 'Admin Mikrotik',
      status: 'Pending',
      timestamp: '18 Des 2026 • 10:40',
    ),
    const SystemCaseItem(
      id: 'apr-3',
      title: 'Aktivasi Katalog Promo Akhir Tahun',
      subtitle: 'Persetujuan kampanye diskon etalase',
      module: 'Shop Sphere',
      status: 'Selesai',
      timestamp: '17 Des 2026 • 16:20',
    ),
  ];

  final List<SystemCaseItem> _violations = [
    const SystemCaseItem(
      id: 'vio-1',
      title: 'Pelanggaran Batas Stok & Harga Tidak Wajar',
      subtitle: 'Toko: Sumber Makmur • Dilaporkan sistem otomatis',
      module: 'Seller Sphere',
      status: 'Ditinjau',
      timestamp: '18 Des 2026 • 08:50',
      badgeText: 'Sedang',
    ),
    const SystemCaseItem(
      id: 'vio-2',
      title: 'Penggunaan Bandwidth Melebihi Kuota Paket',
      subtitle: 'Client ID: CC-8821 • Terdeteksi traffic abnormal',
      module: 'Client Connect',
      status: 'Pending',
      timestamp: '18 Des 2026 • 11:05',
      badgeText: 'Tinggi',
    ),
  ];

  final List<SystemCaseItem> _complaints = [
    const SystemCaseItem(
      id: 'cmp-1',
      title: 'Pesanan Belum Terkirim Melewati Estimasi',
      subtitle: 'Pelanggan: Rina W. • Order #SHP-90412',
      module: 'Shop Sphere',
      status: 'Pending',
      timestamp: '18 Des 2026 • 11:30',
    ),
    const SystemCaseItem(
      id: 'cmp-2',
      title: 'Koneksi Terputus Berkala Saat Login Captive',
      subtitle: 'Pelanggan: Budi S. • Perangkat terhubung ke AP-02',
      module: 'Client Connect',
      status: 'Ditinjau',
      timestamp: '18 Des 2026 • 11:55',
    ),
  ];

  final List<ModuleUserUsage> _userUsages = const [
    ModuleUserUsage(
      moduleName: 'Shop Sphere',
      activeUsers: 640,
      totalSessions: 1920,
      color: Colors.blue,
    ),
    ModuleUserUsage(
      moduleName: 'Seller Sphere',
      activeUsers: 185,
      totalSessions: 540,
      color: Colors.teal,
    ),
    ModuleUserUsage(
      moduleName: 'Admin Mikrotik',
      activeUsers: 42,
      totalSessions: 198,
      color: Colors.deepOrange,
    ),
    ModuleUserUsage(
      moduleName: 'Client Connect',
      activeUsers: 490,
      totalSessions: 1410,
      color: Colors.indigo,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  List<SystemCaseItem> _applyFilters(List<SystemCaseItem> source) {
    return source.where((item) {
      final matchModule =
          _selectedModule == 'Semua' || item.module == _selectedModule;
      final matchStatus =
          _selectedStatus == 'Semua' ||
          item.status.toLowerCase() == _selectedStatus.toLowerCase();
      return matchModule && matchStatus;
    }).toList();
  }

  void _handleApprovalDecision(String id, bool approved) {
    final index = _approvals.indexWhere((e) => e.id == id);
    if (index == -1) return;

    final current = _approvals[index];
    setState(() {
      _approvals[index] = SystemCaseItem(
        id: current.id,
        title: current.title,
        subtitle: current.subtitle,
        module: current.module,
        status: approved ? 'Disetujui' : 'Ditolak',
        timestamp: current.timestamp,
        badgeText: current.badgeText,
      );
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          approved ? 'Item approval disetujui' : 'Item approval ditolak',
        ),
      ),
    );
  }

  void _handleMarkResolved(List<SystemCaseItem> list, String id, String label) {
    final index = list.indexWhere((e) => e.id == id);
    if (index == -1) return;

    final current = list[index];
    setState(() {
      list[index] = SystemCaseItem(
        id: current.id,
        title: current.title,
        subtitle: current.subtitle,
        module: current.module,
        status: 'Selesai',
        timestamp: current.timestamp,
        badgeText: current.badgeText,
      );
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$label ditandai selesai')),
    );
  }

  void _handleRefresh() {
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Data sistem diperbarui')),
    );
  }

  void _handleApplyFilter(SystemFilterResult filter) {
    setState(() {
      _selectedModule = filter.module;
      _selectedStatus = filter.status;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Filter: Modul=${filter.module}, Status=${filter.status}'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentTab = _tabController.index;

    return Scaffold(
      appBar: SystemAppBar(
        onRefresh: _handleRefresh,
      ),
      drawerEnableOpenDragGesture: false,
      endDrawerEnableOpenDragGesture: false,
      drawer: SystemMainDrawer(
        selectedTabIndex: currentTab,
        onSelectTab: (index) => _tabController.animateTo(index),
        onBackHome: () => Navigator.maybePop(context),
      ),
      endDrawer: SystemEndDrawer(
        initialModule: _selectedModule,
        initialStatus: _selectedStatus,
        onApplyFilter: _handleApplyFilter,
      ),
      body: SystemBody(
        tabController: _tabController,
        approvals: _applyFilters(_approvals),
        violations: _applyFilters(_violations),
        complaints: _applyFilters(_complaints),
        userUsages: _selectedModule == 'Semua'
            ? _userUsages
            : _userUsages
                .where((u) => u.moduleName == _selectedModule)
                .toList(),
        onDecisionApproval: _handleApprovalDecision,
        onMarkResolved: (id) {
          if (currentTab == 1) {
            _handleMarkResolved(_violations, id, 'Pelanggaran');
          } else if (currentTab == 2) {
            _handleMarkResolved(_complaints, id, 'Komplain');
          }
        },
      ),
    );
  }
}
