import 'package:flutter/material.dart';
import 'package:matrix_sphere/presentations/screens/attendance/data/attendance_data.dart';
import 'package:matrix_sphere/presentations/screens/attendance/widgets/attendance_main_drawer.dart';
import 'package:shared_core/core/sync_controller.dart';

import 'widgets/attendance_list_appbar.dart';
import 'widgets/attendance_list_body.dart';
import 'widgets/attendance_list_end_drawer.dart';

class AttendanceListScreen extends StatefulWidget {
  final List<AttendanceRecord>? initialRecords;
  final ValueChanged<AttendanceDrawerRoute>? onSelectDrawerRoute;
  final VoidCallback? onLogout;

  const AttendanceListScreen({
    super.key,
    this.initialRecords,
    this.onSelectDrawerRoute,
    this.onLogout,
  });

  @override
  State<AttendanceListScreen> createState() => _AttendanceListScreenState();
}

class _AttendanceListScreenState extends State<AttendanceListScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final SyncController _syncController = SyncController();

  late List<AttendanceRecord> _records;
  WorkerGroup _selectedGroup = WorkerGroup.all;
  AttendanceStatus? _selectedStatus;
  bool _onlyCheckedInUid = false;
  bool _isSearching = false;

  @override
  void initState() {
    super.initState();
    _records = List<AttendanceRecord>.from(
      widget.initialRecords ?? AttendanceHardcodeData.sampleRecords,
    );
  }

  @override
  void dispose() {
    _syncController.dispose();
    super.dispose();
  }

  int get _checkedInUidCount => _records
      .where((r) => r.checkInTime != null && r.checkInTime!.trim().isNotEmpty)
      .length;

  Future<void> _refreshRecords() async {
    try {
      await _syncController.run(() async {
        await Future<void>.delayed(const Duration(milliseconds: 450));
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Gagal sinkronisasi UID: ${_syncController.lastError}'),
          ),
        );
    }
  }

  void _handleToggleAttendance(
    AttendanceRecord record, {
    required bool isCheckOut,
  }) {
    final now = TimeOfDay.now();
    final formatted =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

    final index = _records.indexWhere((r) => r.id == record.id);
    if (index == -1) return;

    setState(() {
      _records[index] = isCheckOut
          ? record.copyWith(checkOutTime: formatted)
          : record.copyWith(
              checkInTime: formatted,
              status: AttendanceStatus.present,
              isVerifiedByLocation: true,
            );
    });

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            isCheckOut
                ? 'Check-out ${record.workerName} (${record.workerId}) jam $formatted'
                : 'Check-in ${record.workerName} (${record.workerId}) jam $formatted',
          ),
        ),
      );
  }

  void _showRecordDetail(AttendanceRecord record) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              record.workerName,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 4),
            Text('UID: ${record.workerId}'),
            Text('Jabatan: ${record.roleTitle}'),
            Text('Lokasi: ${record.locationLabel} • ${record.shiftLabel}'),
            Text(
              'Masuk: ${record.checkInTime ?? '-'} • Pulang: ${record.checkOutTime ?? '-'}',
            ),
            if (record.notes.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text('Catatan: ${record.notes}'),
            ],
          ],
        ),
      ),
    );
  }

  void _handleDrawerRoute(AttendanceDrawerRoute route) {
    if (widget.onSelectDrawerRoute != null) {
      widget.onSelectDrawerRoute!(route);
      return;
    }

    final message = switch (route) {
      AttendanceDrawerRoute.attendanceHome => 'Buka halaman Absensi Hari Ini',
      AttendanceDrawerRoute.attendanceHistory =>
        'Sudah di Daftar Kehadiran ($_checkedInUidCount/${_records.length} UID)',
      AttendanceDrawerRoute.leaveRequest => 'Pengajuan izin/cuti (mode hardcode)',
      AttendanceDrawerRoute.companyProfile =>
        AttendanceHardcodeData.defaultCompanyName,
      AttendanceDrawerRoute.settings =>
        'Radius maks: ${AttendanceHardcodeData.maxRadiusMeters} m',
    };

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      appBar: AttendanceAppBar(
        title: 'Daftar Kehadiran (UID)',
        checkedInUidCount: _checkedInUidCount,
        totalWorkers: _records.length,
        isSearching: _isSearching,
        syncController: _syncController,
        onToggleSearch: () => setState(() => _isSearching = !_isSearching),
        onRefresh: _refreshRecords,
      ),
      drawer: AttendanceMainDrawer(
        activeRoute: AttendanceDrawerRoute.attendanceHistory,
        onSelectRoute: _handleDrawerRoute,
        onLogout: widget.onLogout,
      ),
      endDrawer: const AttendanceEndDrawer(),
      body: AttendanceBody(
        records: _records,
        selectedGroup: _selectedGroup,
        selectedStatus: _selectedStatus,
        onlyCheckedInUid: _onlyCheckedInUid,
        isSearching: _isSearching,
        onGroupChanged: (group) => setState(() => _selectedGroup = group),
        onStatusChanged: (status) => setState(() => _selectedStatus = status),
        onOnlyCheckedInUidChanged: (val) =>
            setState(() => _onlyCheckedInUid = val),
        onToggleAttendance: _handleToggleAttendance,
        onSelectRecord: _showRecordDetail,
        onRefresh: _refreshRecords,
      ),
    );
  }
}
