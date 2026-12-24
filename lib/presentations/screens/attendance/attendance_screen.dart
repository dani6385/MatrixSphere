import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix_sphere/navigations/sync_controller.dart';

import 'data/attendance_data.dart';
import 'widgets/attendance_body.dart';
import 'widgets/attendance_end_drawer.dart';
import 'widgets/attendance_main_drawer.dart';

mixin AttendanceSyncMixin<T extends StatefulWidget> on State<T> {
  bool isSyncing = false;

  Future<void> runSync(Future<void> Function() action) async {
    if (isSyncing) return;
    setState(() => isSyncing = true);
    try {
      await action();
    } finally {
      if (mounted) {
        setState(() => isSyncing = false);
      }
    }
  }
}

class AttendanceScreen extends StatefulWidget {
  final Widget? bottomNavigationBar;

  const AttendanceScreen({super.key, this.bottomNavigationBar});

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen>
    with AttendanceSyncMixin<AttendanceScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final SyncController _sync = SyncController();

  late List<AttendanceRecord> _records;
  WorkerGroup _selectedGroup = WorkerGroup.all;
  AttendanceStatus? _selectedStatus;

  @override
  void initState() {
    super.initState();
    _records = AttendanceSeed.todayRecords();
  }

  @override
  void dispose() {
    _sync.dispose(); // <- 2. Wajib di-dispose
    super.dispose();
  }

  String _formatNowWib() {
    final now = DateTime.now();
    final hh = now.hour.toString().padLeft(2, '0');
    final mm = now.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  Future<void> _syncAttendanceLogs() {
    return runSync(() async {
      // Ganti dengan fetch/sync RTDB absensi pekerja Seller & Matrix
      await Future<void>.delayed(const Duration(milliseconds: 500));
    });
  }

  void _toggleAttendance(AttendanceRecord target, {required bool isCheckOut}) {
    final timeNow = _formatNowWib();
    setState(() {
      _records = _records.map((r) {
        if (r.id != target.id) return r;
        if (isCheckOut) {
          return r.copyWith(
            checkOutTime: timeNow,
            notes: 'Check-out tercatat pukul $timeNow WIB.',
          );
        }
        return r.copyWith(
          checkInTime: timeNow,
          status: AttendanceStatus.present,
          isVerifiedByLocation: true,
          notes: 'Check-in tercatat pukul $timeNow WIB.',
        );
      }).toList();
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isCheckOut
              ? '${target.workerName} check-out pukul $timeNow WIB.'
              : '${target.workerName} check-in pukul $timeNow WIB.',
        ),
      ),
    );
  }

  void _quickCheckInFirstPending() {
    final idx = _records.indexWhere((r) => r.checkInTime == null);
    if (idx == -1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Semua pekerja sudah melakukan check-in.'),
        ),
      );
      return;
    }
    _toggleAttendance(_records[idx], isCheckOut: false);
  }

  Future<void> _exportRekap() async {
    final lines = _records
        .map((r) {
          final grup = r.group == WorkerGroup.seller ? 'Seller' : 'Matrix';
          return '${r.workerName} ($grup) | ${r.status.name} | In: ${r.checkInTime ?? '-'} | Out: ${r.checkOutTime ?? '-'}';
        })
        .join('\n');

    await Clipboard.setData(ClipboardData(text: lines));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Rekap absensi disalin ke clipboard.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _sync,
      builder: (context, _) {
        return Scaffold(
          key: _scaffoldKey,
          extendBody: widget.bottomNavigationBar != null,
          appBar: AppBar(
            title: const Text('Attendance'),
            leading: IconButton(
              icon: const Icon(Icons.menu),
              tooltip: 'Menu Attendance',
              onPressed: () => _scaffoldKey.currentState?.openDrawer(),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.sync),
                tooltip: 'Sinkronkan absensi',
                onPressed: isSyncing ? null : _syncAttendanceLogs,
              ),
              IconButton(
                icon: const Icon(Icons.tune),
                tooltip: 'Filter & Rekap',
                onPressed: () => _scaffoldKey.currentState?.openEndDrawer(),
              ),
            ],
            bottom: isSyncing
                ? const PreferredSize(
                    preferredSize: Size.fromHeight(2),
                    child: LinearProgressIndicator(minHeight: 2),
                  )
                : null,
          ),
          drawer: AttendanceMainDrawer(
            selectedGroup: _selectedGroup,
            onSelectGroup: (group) => setState(() => _selectedGroup = group),
            onQuickCheckIn: _quickCheckInFirstPending,
            onOpenHistory: () => context.push('/attendance-history'),
            onOpenLeave: () => context.push('/attendance-leave'),
            onOpenLocation: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Geofence aktif: Store & NOC')),
              );
            },
          ),
          endDrawer: AttendanceEndDrawer(
            selectedStatus: _selectedStatus,
            onSelectStatus: (status) =>
                setState(() => _selectedStatus = status),
            onExportRekap: _exportRekap,
            onSyncLogs: _syncAttendanceLogs,
          ),
          body: AttendanceBody(
            records: _records,
            selectedGroup: _selectedGroup,
            selectedStatus: _selectedStatus,
            onGroupChanged: (group) => setState(() => _selectedGroup = group),
            onStatusChanged: (status) =>
                setState(() => _selectedStatus = status),
            onToggleAttendance: _toggleAttendance,
            onRefresh: _syncAttendanceLogs,
          ),
          bottomNavigationBar: widget.bottomNavigationBar,
        );
      },
    );
  }
}
