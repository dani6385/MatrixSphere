import 'package:flutter/material.dart';

import 'widgets/attendance_calendar_appbar.dart';
import 'widgets/attendance_calendar_body.dart';
import 'widgets/attendance_calendar_data.dart';

class AttendanceCalendarScreen extends StatefulWidget {
  final String? workerId;

  const AttendanceCalendarScreen({
    super.key,
    this.workerId,
  });

  @override
  State<AttendanceCalendarScreen> createState() =>
      _AttendanceCalendarScreenState();
}

class _AttendanceCalendarScreenState extends State<AttendanceCalendarScreen> {
  late DateTime _focusedMonth;
  late DateTime _selectedDate;
  bool _isSyncing = false;
  bool _showLegend = true;

  late List<AttendanceCalendarRecord> _records;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _focusedMonth = DateTime(now.year, now.month, 1);
    _selectedDate = DateTime(now.year, now.month, now.day);

    final allRecords = [
      AttendanceCalendarRecord(
        id: 'CAL-001',
        workerId: 'W-001',
        workerName: 'Dani Nurjaman',
        department: 'Operasional Lapangan',
        date: DateTime(now.year, now.month, now.day),
        checkIn: '07:45',
        checkOut: '16:12',
        shiftLabel: 'Shift Pagi (WIB)',
        status: AttendanceCalendarStatus.present,
        note: 'Monitoring pompa booster 1.5 PK & RS485 normal.',
      ),
      AttendanceCalendarRecord(
        id: 'CAL-002',
        workerId: 'W-002',
        workerName: 'Rina Kusuma',
        department: 'Infrastruktur',
        date: DateTime(now.year, now.month, now.day),
        checkIn: '08:22',
        checkOut: null,
        shiftLabel: 'Shift Pagi (WIB)',
        status: AttendanceCalendarStatus.late,
        note: 'Audit node Omada Central.',
      ),
      AttendanceCalendarRecord(
        id: 'CAL-003',
        workerId: 'W-003',
        workerName: 'Budi Santoso',
        department: 'Operasional Lapangan',
        date: DateTime(now.year, now.month, now.day).subtract(
          const Duration(days: 1),
        ),
        checkIn: '--:--',
        checkOut: null,
        shiftLabel: 'Shift Pagi (WIB)',
        status: AttendanceCalendarStatus.leave,
        note: 'Cuti disetujui.',
      ),
      AttendanceCalendarRecord(
        id: 'CAL-004',
        workerId: 'W-001',
        workerName: 'Dani Nurjaman',
        department: 'Operasional Lapangan',
        date: DateTime(now.year, now.month, now.day).subtract(
          const Duration(days: 2),
        ),
        checkIn: '07:50',
        checkOut: '16:05',
        shiftLabel: 'Shift Pagi (WIB)',
        status: AttendanceCalendarStatus.present,
        note: 'Kalibrasi sensor level tangki 20.000L.',
      ),
      AttendanceCalendarRecord(
        id: 'CAL-005',
        workerId: 'W-004',
        workerName: 'Siti Rahmawati',
        department: 'Administrasi',
        date: DateTime(now.year, now.month, now.day).subtract(
          const Duration(days: 3),
        ),
        checkIn: '--:--',
        checkOut: null,
        shiftLabel: 'Shift Pagi (WIB)',
        status: AttendanceCalendarStatus.absent,
        note: 'Tidak ada keterangan.',
      ),
    ];

    _records = widget.workerId == null
        ? allRecords
        : allRecords.where((r) => r.workerId == widget.workerId).toList();
  }

  void _shiftMonth(int deltaMonths) {
    setState(() {
      _focusedMonth = DateTime(
        _focusedMonth.year,
        _focusedMonth.month + deltaMonths,
        1,
      );
      final maxDay = DateTime(
        _focusedMonth.year,
        _focusedMonth.month + 1,
        0,
      ).day;
      final clampedDay =
          _selectedDate.day > maxDay ? maxDay : _selectedDate.day;
      _selectedDate = DateTime(
        _focusedMonth.year,
        _focusedMonth.month,
        clampedDay,
      );
    });
  }

  void _jumpToToday() {
    final now = DateTime.now();
    setState(() {
      _focusedMonth = DateTime(now.year, now.month, 1);
      _selectedDate = DateTime(now.year, now.month, now.day);
    });
  }

  Future<void> _refreshRecords() async {
    if (_isSyncing) return;
    setState(() => _isSyncing = true);
    try {
      // Ganti dengan fetch RTDB/cache sesuai aturan akses database.rules.json
      await Future<void>.delayed(const Duration(milliseconds: 500));
    } finally {
      if (mounted) {
        setState(() => _isSyncing = false);
      }
    }
  }

  void _showRecordSheet(AttendanceCalendarRecord record) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        final scheme = Theme.of(context).colorScheme;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  record.workerName,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${record.workerId} • ${record.department}',
                  style: TextStyle(color: scheme.onSurfaceVariant),
                ),
                const Divider(height: 24),
                _CalendarDetailRow(label: 'Shift', value: record.shiftLabel),
                _CalendarDetailRow(
                  label: 'Jam',
                  value:
                      'Masuk ${record.checkIn} • Pulang ${record.checkOut ?? '--:--'}',
                ),
                if (record.note != null && record.note!.isNotEmpty)
                  _CalendarDetailRow(label: 'Catatan', value: record.note!),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AttendanceCalendarAppBar(
        title: widget.workerId == null
            ? 'Kalender Absensi'
            : 'Kalender • ${widget.workerId}',
        focusedMonth: _focusedMonth,
        isSyncing: _isSyncing,
        showLegend: _showLegend,
        onPreviousMonth: () => _shiftMonth(-1),
        onNextMonth: () => _shiftMonth(1),
        onTodayTap: _jumpToToday,
        onToggleLegend: () => setState(() => _showLegend = !_showLegend),
        onRefreshTap: _refreshRecords,
      ),
      body: AttendanceCalendarBody(
        focusedMonth: _focusedMonth,
        selectedDate: _selectedDate,
        records: _records,
        showLegend: _showLegend,
        onDateSelected: (date) {
          setState(() {
            _selectedDate = date;
            _focusedMonth = DateTime(date.year, date.month, 1);
          });
        },
        onRecordTap: _showRecordSheet,
        onRefresh: _refreshRecords,
      ),
    );
  }
}

class _CalendarDetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _CalendarDetailRow({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 76,
            child: Text(
              label,
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}
