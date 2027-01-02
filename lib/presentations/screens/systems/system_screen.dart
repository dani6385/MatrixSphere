import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:matrix_sphere/navigations/division_access.dart';
import 'package:shared_core/shared_core.dart';
import 'package:shared_services/shared_services.dart';
import 'package:shared_ui/shared_ui.dart';

import 'widgets/approval_worker_log_screen.dart';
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
  bool _canBanSeller = false;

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
    unawaited(_syncViolationAccessAndData());
  }

  Future<void> _syncViolationAccessAndData() async {
    if (Firebase.apps.isEmpty) return;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    try {
      final canBan = await hasDivisionAccess(
        DivisionAccess.violationReview,
        uid: uid,
      );
      if (mounted) setState(() => _canBanSeller = canBan);
    } catch (_) {
      if (mounted) setState(() => _canBanSeller = false);
    }

    try {
      final raw = await rtdbService.getMap('violations/shops');
      if (raw == null || raw.isEmpty || !mounted) return;

      final loaded = <SystemCaseItem>[];
      raw.forEach((key, value) {
        final map = SafeParse.asStringMap(value);
        if (map.isEmpty) return;
        final shopId = SafeParse.asString(map['shopId'], fallback: key);
        final rawStatus = SafeParse.asString(
          map['status'],
          fallback: 'pending',
        ).toLowerCase();
        final displayStatus = switch (rawStatus) {
          'banned' => 'Banned',
          'resolved' || 'selesai' => 'Selesai',
          'reviewed' || 'ditinjau' => 'Ditinjau',
          _ => 'Pending',
        };
        final tsMs = SafeParse.asTimestampMs(
          map['bannedAt'] ?? map['updatedAt'] ?? map['createdAt'],
        );
        final tsDt = DateFormatter.fromTimestampMs(tsMs);

        loaded.add(
          SystemCaseItem(
            id: key,
            shopId: shopId,
            ownerUid: SafeParse.asString(map['ownerUid']).isNotEmpty
                ? SafeParse.asString(map['ownerUid'])
                : null,
            title: SafeParse.asString(
              map['title'],
              fallback: 'Pelanggaran Toko $shopId',
            ),
            subtitle: SafeParse.asString(
              map['description'] ?? map['subtitle'],
              fallback: 'Shop ID: $shopId',
            ),
            module: 'Seller Sphere',
            status: displayStatus,
            timestamp: tsDt != null ? DateFormatter.formatDateTime(tsDt) : '-',
            badgeText: SafeParse.asString(
              map['severity'],
              fallback: rawStatus == 'banned' ? 'Banned' : 'Tinggi',
            ),
            actionByUid: SafeParse.asString(map['bannedByUid']).isNotEmpty
                ? SafeParse.asString(map['bannedByUid'])
                : null,
            actionReason: SafeParse.asString(map['banReason']).isNotEmpty
                ? SafeParse.asString(map['banReason'])
                : null,
          ),
        );
      });

      if (loaded.isNotEmpty && mounted) {
        setState(() {
          for (final item in loaded) {
            final idx = _violations.indexWhere((v) => v.id == item.id);
            if (idx == -1) {
              _violations.insert(0, item);
            } else {
              _violations[idx] = item;
            }
          }
        });
      }
    } catch (_) {
      // Tetap gunakan daftar pelanggaran yang tersedia bila RTDB kosong / dibatasi.
    }
  }

  Future<void> _openApprovalLog() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => const ApprovalWorkerLogScreen(),
      ),
    );
  }

  Future<void> _handleBanViolation(SystemCaseItem item) async {
    final actorUid = FirebaseAuth.instance.currentUser?.uid.trim() ?? '';
    if (actorUid.isEmpty) {
      showCenterSnackBar(
        context,
        'Silakan login terlebih dahulu untuk menindak pelanggaran.',
        isError: true,
      );
      return;
    }

    final allowed = await hasDivisionAccess(
      DivisionAccess.violationReview,
      uid: actorUid,
    );
    if (!mounted) return;
    setState(() => _canBanSeller = allowed);

    if (!allowed) {
      showCenterSnackBar(
        context,
        'Akses ditolak: hanya ${DivisionAccess.labelOf(DivisionAccess.violationReview)} yang dapat menindak banned seller.',
        isError: true,
      );
      return;
    }

    final reasonCtrl = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tindak Banned Seller?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${item.title}'
              '${item.shopId != null ? '\nShop ID: ${item.shopId}' : ''}',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: reasonCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Alasan banned (wajib)',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red.shade800,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              final text = reasonCtrl.text.trim();
              if (text.isEmpty) {
                showCenterSnackBar(
                  ctx,
                  'Mohon isi alasan banned terlebih dahulu.',
                  isError: true,
                );
                return;
              }
              Navigator.of(ctx).pop(text);
            },
            child: const Text('Banned Seller'),
          ),
        ],
      ),
    );
    reasonCtrl.dispose();

    if (reason == null || !mounted) return;

    final nowIso = DateTime.now().toIso8601String();
    final targetShopId = item.shopId?.trim() ?? '';

    if (targetShopId.isNotEmpty) {
      try {
        await rtdbService.updateData('shopId/$targetShopId', {
          'status': 'banned',
          'active': false,
          'verified': false,
          'bannedAt': nowIso,
          'bannedByUid': actorUid,
          'banReason': reason,
        });
      } catch (e) {
        if (!mounted) return;
        showCenterSnackBar(
          context,
          FirebaseErrorMapper.toMessage(
            e,
            fallback: 'Gagal memperbarui status banned di RTDB.',
          ),
          isError: true,
        );
        return;
      }

      try {
        await rtdbService.updateData('violations/shops/${item.id}', {
          'shopId': targetShopId,
          'status': 'banned',
          'bannedAt': nowIso,
          'bannedByUid': actorUid,
          'banReason': reason,
        });
      } catch (_) {}
    }

    if (!mounted) return;
    final idx = _violations.indexWhere((e) => e.id == item.id);
    if (idx != -1) {
      final current = _violations[idx];
      setState(() {
        _violations[idx] = SystemCaseItem(
          id: current.id,
          title: current.title,
          subtitle: current.subtitle,
          module: current.module,
          status: 'Banned',
          timestamp: current.timestamp,
          badgeText: 'Banned',
          shopId: current.shopId,
          ownerUid: current.ownerUid,
          actionByUid: actorUid,
          actionReason: reason,
        );
      });
    }

    showCenterSnackBar(
      context,
      targetShopId.isNotEmpty
          ? 'Seller ($targetShopId) berhasil di-banned.'
          : 'Kasus pelanggaran ditandai Banned.',
      isSuccess: true,
    );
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

    showCenterSnackBar(context, '$label ditandai selesai');
  }

  void _handleRefresh() {
    unawaited(_syncViolationAccessAndData());
    setState(() {});
    showCenterSnackBar(context, 'Data sistem diperbarui');
  }

  void _handleApplyFilter(SystemFilterResult filter) {
    setState(() {
      _selectedModule = filter.module;
      _selectedStatus = filter.status;
    });

    showCenterSnackBar(
      context,
      'Filter: Modul=${filter.module}, Status=${filter.status}',
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentTab = _tabController.index;

    return Scaffold(
      appBar: SystemAppBar(
        onRefresh: _handleRefresh,
        onOpenApprovalLog: () => unawaited(_openApprovalLog()),
      ),
      drawerEnableOpenDragGesture: false,
      endDrawerEnableOpenDragGesture: false,
      drawer: SystemMainDrawer(
        selectedTabIndex: currentTab,
        onSelectTab: (index) => _tabController.animateTo(index),
        onOpenApprovalLog: () => unawaited(_openApprovalLog()),
        onBackHome: () => Navigator.maybePop(context),
      ),
      endDrawer: SystemEndDrawer(
        initialModule: _selectedModule,
        initialStatus: _selectedStatus,
        onApplyFilter: _handleApplyFilter,
      ),
      body: SystemBody(
        tabController: _tabController,
        violations: _applyFilters(_violations),
        complaints: _applyFilters(_complaints),
        userUsages: _selectedModule == 'Semua'
            ? _userUsages
            : _userUsages
                .where((u) => u.moduleName == _selectedModule)
                .toList(),
        onBanViolation: (item) => unawaited(_handleBanViolation(item)),
        canBanSeller: _canBanSeller,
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
