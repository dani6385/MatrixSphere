import 'package:flutter/material.dart';

import 'widgets/attendance_history_appbar.dart';
import 'widgets/attendance_history_body.dart';
import 'widgets/attendance_history_data.dart';

class AttendanceHistoryScreen extends StatefulWidget {
  const AttendanceHistoryScreen({super.key});

  @override
  State<AttendanceHistoryScreen> createState() => _AttendanceHistoryScreenState();
}

class _AttendanceHistoryScreenState extends State<AttendanceHistoryScreen> {
  final TextEditingController _searchController = TextEditingController();

  bool _isSearching = false;
  bool _isSyncing = false;
  String _searchQuery = '';
  DateTimeRange? _dateRange;

  late List<AttendanceHistoryItem> _records;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _records = [
      AttendanceHistoryItem(
        id: 'ATT-101',
        workerId: 'W-001',
        workerName: 'Dani Nurjaman',
        department: 'Operasional Lapangan',
        date: DateTime(now.year, now.month, now.day),
        checkIn: '07:48',
        checkOut: '16:10',
        shiftLabel: 'Shift Pagi (WIB)',
        locationLabel: 'Pompa Booster 1.5 PK • Tangki 20.000L',
        status: AttendanceStatus.present,
        note: 'Cek RS485 & panel kontrol selesai.',
      ),
      AttendanceHistoryItem(
        id: 'ATT-102',
        workerId: 'W-002',
        workerName: 'Rina Kusuma',
        department: 'Infrastruktur',
        date: DateTime(now.year, now.month, now.day),
        checkIn: '08:19',
        checkOut: null,
        shiftLabel: 'Shift Pagi (WIB)',
        locationLabel: 'Omada Central / NOC',
        status: AttendanceStatus.late,
        note: 'Kendala lalu lintas di jalur utama.',
      ),
      AttendanceHistoryItem(
        id: 'ATT-103',
        workerId: 'W-003',
        workerName: 'Budi Santoso',
        department: 'Operasional Lapangan',
        date: DateTime(now.year, now.month, now.day).subtract(
          const Duration(days: 1),
        ),
        checkIn: '--:--',
        checkOut: null,
        shiftLabel: 'Shift Pagi (WIB)',
        locationLabel: 'Operasional Lapangan',
        status: AttendanceStatus.leave,
        note: 'Cuti tahunan terverifikasi.',
      ),
      AttendanceHistoryItem(
        id: 'ATT-104',
        workerId: 'W-004',
        workerName: 'Siti Rahmawati',
        department: 'Administrasi',
        date: DateTime(now.year, now.month, now.day).subtract(
          const Duration(days: 2),
        ),
        checkIn: '--:--',
        checkOut: null,
        shiftLabel: 'Shift Pagi (WIB)',
        locationLabel: 'Kantor Pusat',
        status: AttendanceStatus.absent,
        note: 'Belum ada konfirmasi kehadiran.',
      ),
    ];
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _toggleSearch() {
    setState(() {
      if (_isSearching) {
        _searchController.clear();
        _searchQuery = '';
      }
      _isSearching = !_isSearching;
    });
  }

  Future<void> _pickDateRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 2, 1, 1),
      lastDate: DateTime(now.year + 1, 12, 31),
      initialDateRange: _dateRange ??
          DateTimeRange(
            start: now.subtract(const Duration(days: 7)),
            end: now,
          ),
    );
    if (!mounted || picked == null) return;
    setState(() => _dateRange = picked);
  }

  Future<void> _refreshRecords() async {
    if (_isSyncing) return;
    setState(() => _isSyncing = true);
    try {
      // Ganti dengan query/sync Firebase Realtime Database sesuai aturan akses
      await Future<void>.delayed(const Duration(milliseconds: 500));
    } finally {
      if (mounted) {
        setState(() => _isSyncing = false);
      }
    }
  }

  void _exportSummary() {
    final total = _records.length;
    final hadir =
        _records.where((r) => r.status == AttendanceStatus.present).length;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Rekap siap: $hadir dari $total record hadir.'),
      ),
    );
  }

  void _showDetailSheet(AttendanceHistoryItem item) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.workerName,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 4),
                Text('${item.workerId} • ${item.department}'),
                const Divider(height: 24),
                _DetailRow(label: 'Shift', value: item.shiftLabel),
                _DetailRow(label: 'Lokasi', value: item.locationLabel),
                _DetailRow(
                  label: 'Jam',
                  value: 'Masuk ${item.checkIn} • Pulang ${item.checkOut ?? '--:--'}',
                ),
                if (item.note != null && item.note!.isNotEmpty)
                  _DetailRow(label: 'Catatan', value: item.note!),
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
      appBar: AttendanceHistoryAppBar(
        isSearching: _isSearching,
        isSyncing: _isSyncing,
        searchController: _searchController,
        onToggleSearch: _toggleSearch,
        onSearchChanged: (value) => setState(() => _searchQuery = value),
        onPickDateRange: _pickDateRange,
        onRefreshTap: _refreshRecords,
        onExportTap: _exportSummary,
      ),
      body: AttendanceHistoryBody(
        records: _records,
        searchQuery: _searchQuery,
        dateRange: _dateRange,
        onRefresh: _refreshRecords,
        onClearDateRange: () => setState(() => _dateRange = null),
        onItemTap: _showDetailSheet,
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 84,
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
