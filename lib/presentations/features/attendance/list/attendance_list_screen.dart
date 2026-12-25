import 'dart:async';

import 'package:flutter/material.dart';
import 'package:matrix_sphere/presentations/screens/attendance/data/attendance_data.dart';
import 'package:shared_core/core/sync_controller.dart';

import 'widgets/attendance_list_appbar.dart';
import 'widgets/attendance_list_body.dart';
import 'widgets/attendance_list_end_drawer.dart';
import 'widgets/attendance_list_main_drawer.dart';

enum AttendanceListDrawerAction {
  quickCheckIn,
  openHistory,
  openLeave,
  openLocation,
  exportRekap,
}

class AttendanceListScreen extends StatefulWidget {
  final List<AttendanceRecord>? initialRecords;
  final ValueChanged<AttendanceListDrawerAction>? onDrawerAction;
  final Future<void> Function()? onSyncLogs;
  final Future<void> Function(List<AttendanceRecord> records)? onExportRekap;

  const AttendanceListScreen({
    super.key,
    this.initialRecords,
    this.onDrawerAction,
    this.onSyncLogs,
    this.onExportRekap,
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
        if (widget.onSyncLogs != null) {
          await widget.onSyncLogs!();
        } else {
          await Future<void>.delayed(const Duration(milliseconds: 450));
        }
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Gagal sinkronisasi UID: ${_syncController.lastError}',
            ),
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
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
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

  void _dispatchAction(
    AttendanceListDrawerAction action,
    String fallbackMessage,
  ) {
    if (widget.onDrawerAction != null) {
      widget.onDrawerAction!(action);
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(fallbackMessage)));
  }

  Future<void> _handleExportRekap() async {
    if (widget.onExportRekap != null) {
      await widget.onExportRekap!(_records);
      return;
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            'Rekap siap: $_checkedInUidCount/${_records.length} UID tercatat.',
          ),
        ),
      );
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
        selectedGroup: _selectedGroup,
        onSelectGroup: (group) => setState(() => _selectedGroup = group),
        onQuickCheckIn: () => _dispatchAction(
          AttendanceListDrawerAction.quickCheckIn,
          'Buka fitur Check-in / Check-out cepat',
        ),
        onOpenHistory: () => _dispatchAction(
          AttendanceListDrawerAction.openHistory,
          'Riwayat kehadiran ($_checkedInUidCount/${_records.length} UID)',
        ),
        onOpenLeave: () => _dispatchAction(
          AttendanceListDrawerAction.openLeave,
          'Pengajuan izin & cuti',
        ),
        onOpenLocation: () => _dispatchAction(
          AttendanceListDrawerAction.openLocation,
          'Radius maks: ${AttendanceHardcodeData.maxRadiusMeters} m',
        ),
      ),
      endDrawer: AttendanceEndDrawer(
        selectedStatus: _selectedStatus,
        onSelectStatus: (status) => setState(() => _selectedStatus = status),
        onExportRekap: () => unawaited(_handleExportRekap()),
        onSyncLogs: () => unawaited(_refreshRecords()),
      ),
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
