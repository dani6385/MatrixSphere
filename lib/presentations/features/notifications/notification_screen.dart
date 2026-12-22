import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'widgets/notification_appbar.dart';
import 'widgets/notification_body.dart';
import 'widgets/notification_data.dart';

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  final Set<String> _selectedIds = <String>{};
  bool _isSyncing = false;
  String? _errorBanner;

  late List<NotificationItem> _items;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _items = [
      NotificationItem(
        id: 'N-001',
        title: 'Anomali Tekanan Pompa 1.5 PK',
        body:
            'Pembacaan sensor RS485 pada tangki 20.000L melewati batas atas di rentang 180m.',
        category: NotificationCategory.telemetry,
        severity: NotificationSeverity.critical,
        timestamp: now.subtract(const Duration(minutes: 12)),
        isPinned: true,
        routeTarget: '/monitor',
        actorName: 'ESP32-RS485-01',
        sourcePath: 'telemetry/logs/admin_mikrotik',
      ),
      NotificationItem(
        id: 'N-002',
        title: 'Permintaan Approval Toko Baru',
        body:
            'Toko "Rumahonline Jaya" menunggu verifikasi administrasi sebelum aktif di katalog.',
        category: NotificationCategory.approval,
        severity: NotificationSeverity.warning,
        timestamp: now.subtract(const Duration(hours: 2)),
        routeTarget: '/system',
        actorName: 'Investigasi Matrix',
        sourcePath: 'approvals/shops',
      ),
      NotificationItem(
        id: 'N-003',
        title: 'Sinkronisasi Data Pekerja Selesai',
        body:
            'Status karyawan pada jalur matrix/employees berhasil divalidasi oleh admin.',
        category: NotificationCategory.attendance,
        severity: NotificationSeverity.info,
        timestamp: now.subtract(const Duration(days: 1, hours: 3)),
        isRead: true,
        routeTarget: '/management',
        actorName: 'Dani Nurjaman',
        sourcePath: 'matrix/employees',
      ),
      NotificationItem(
        id: 'N-004',
        title: 'Percobaan Akses Diblokir',
        body:
            'Sesi tanpa otorisasi terdeteksi pada konfigurasi attendance_config.',
        category: NotificationCategory.security,
        severity: NotificationSeverity.critical,
        timestamp: now.subtract(const Duration(days: 3)),
        routeTarget: '/system',
        actorName: 'Matrix Guard',
        sourcePath: 'matrix_access_control',
      ),
    ];
  }

  int get _unreadCount => _items.where((item) => !item.isRead).length;

  bool get _isSelectionMode => _selectedIds.isNotEmpty;

  void _toggleSelect(String id) {
    setState(() {
      if (_selectedIds.contains(id)) {
        _selectedIds.remove(id);
      } else {
        _selectedIds.add(id);
      }
    });
  }

  void _cancelSelection() {
    setState(_selectedIds.clear);
  }

  Future<void> _refreshNotifications() async {
    if (_isSyncing) return;
    setState(() {
      _isSyncing = true;
      _errorBanner = null;
    });

    try {
      // Ganti blok ini dengan fetch/sync RTDB (misal telemetry/crashes & approvals)
      await Future<void>.delayed(const Duration(milliseconds: 550));
      if (!mounted) return;
      setState(() => _errorBanner = null);
    } catch (e) {
      if (!mounted) return;
      setState(() => _errorBanner = 'Gagal menyinkronkan notifikasi: $e');
    } finally {
      if (mounted) {
        setState(() => _isSyncing = false);
      }
    }
  }

  void _markAllRead() {
    setState(() {
      _items = _items.map((item) => item.copyWith(isRead: true)).toList();
    });
    _showUndoSnackBar(
      message: 'Semua notifikasi ditandai sudah dibaca.',
      previousItems: List<NotificationItem>.from(_items),
    );
  }

  void _clearAll() {
    if (_items.isEmpty) return;
    final backup = List<NotificationItem>.from(_items);
    setState(() {
      _items.clear();
      _selectedIds.clear();
    });
    _showUndoSnackBar(
      message: 'Semua notifikasi dibersihkan.',
      previousItems: backup,
    );
  }

  void _markSelectedRead() {
    final backup = List<NotificationItem>.from(_items);
    final targets = Set<String>.from(_selectedIds);
    setState(() {
      _items = _items
          .map((item) =>
              targets.contains(item.id) ? item.copyWith(isRead: true) : item)
          .toList();
      _selectedIds.clear();
    });
    _showUndoSnackBar(
      message: '${targets.length} notifikasi ditandai dibaca.',
      previousItems: backup,
    );
  }

  void _deleteSelected() {
    final backup = List<NotificationItem>.from(_items);
    final targets = Set<String>.from(_selectedIds);
    setState(() {
      _items.removeWhere((item) => targets.contains(item.id));
      _selectedIds.clear();
    });
    _showUndoSnackBar(
      message: '${targets.length} notifikasi dihapus.',
      previousItems: backup,
    );
  }

  void _toggleRead(NotificationItem target) {
    setState(() {
      _items = _items
          .map((item) => item.id == target.id
              ? item.copyWith(isRead: !item.isRead)
              : item)
          .toList();
    });
  }

  void _togglePin(NotificationItem target) {
    setState(() {
      _items = _items
          .map((item) => item.id == target.id
              ? item.copyWith(isPinned: !item.isPinned)
              : item)
          .toList();
    });
  }

  void _dismissDelete(NotificationItem target) {
    final backup = List<NotificationItem>.from(_items);
    setState(() {
      _items.removeWhere((item) => item.id == target.id);
      _selectedIds.remove(target.id);
    });
    _showUndoSnackBar(
      message: '"${target.title}" dihapus.',
      previousItems: backup,
    );
  }

  void _handleItemTap(NotificationItem item) {
    if (!item.isRead) {
      _toggleRead(item);
    }
    final targetRoute = item.routeTarget;
    if (targetRoute != null && targetRoute.isNotEmpty) {
      context.push(targetRoute);
    }
  }

  void _showUndoSnackBar({
    required String message,
    required List<NotificationItem> previousItems,
  }) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        action: SnackBarAction(
          label: 'Urungkan',
          onPressed: () {
            if (!mounted) return;
            setState(() {
              _items = previousItems;
            });
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: NotificationAppBar(
        unreadCount: _unreadCount,
        isSelectionMode: _isSelectionMode,
        selectedCount: _selectedIds.length,
        isSyncing: _isSyncing,
        onRefresh: _refreshNotifications,
        onMarkAllRead: _unreadCount > 0 ? _markAllRead : null,
        onClearAll: _items.isNotEmpty ? _clearAll : null,
        onCancelSelection: _cancelSelection,
        onMarkSelectedRead: _markSelectedRead,
        onDeleteSelected: _deleteSelected,
      ),
      body: NotificationBody(
        items: _items,
        selectedIds: _selectedIds,
        isSelectionMode: _isSelectionMode,
        errorBanner: _errorBanner,
        onRefresh: _refreshNotifications,
        onItemTap: _handleItemTap,
        onToggleRead: _toggleRead,
        onTogglePin: _togglePin,
        onDismissDelete: _dismissDelete,
        onToggleSelect: _toggleSelect,
      ),
    );
  }
}
