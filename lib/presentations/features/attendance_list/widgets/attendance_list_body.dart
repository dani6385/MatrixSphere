import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:matrix_sphere/presentations/screens/attendance/data/attendance_data.dart';

class AttendanceBody extends StatefulWidget {
  final List<AttendanceRecord> records;
  final WorkerGroup selectedGroup;
  final AttendanceStatus? selectedStatus;
  final bool onlyCheckedInUid;
  final bool isSearching;
  final ValueChanged<WorkerGroup> onGroupChanged;
  final ValueChanged<AttendanceStatus?> onStatusChanged;
  final ValueChanged<bool>? onOnlyCheckedInUidChanged;
  final void Function(AttendanceRecord record, {required bool isCheckOut})
      onToggleAttendance;
  final ValueChanged<AttendanceRecord>? onSelectRecord;
  final Future<void> Function()? onRefresh;

  const AttendanceBody({
    super.key,
    required this.records,
    this.selectedGroup = WorkerGroup.all,
    this.selectedStatus,
    this.onlyCheckedInUid = false,
    this.isSearching = false,
    required this.onGroupChanged,
    required this.onStatusChanged,
    this.onOnlyCheckedInUidChanged,
    required this.onToggleAttendance,
    this.onSelectRecord,
    this.onRefresh,
  });

  @override
  State<AttendanceBody> createState() => _AttendanceBodyState();
}

class _AttendanceBodyState extends State<AttendanceBody> {
  String _searchQuery = '';

  String _statusLabel(AttendanceStatus status) {
    switch (status) {
      case AttendanceStatus.present:
        return 'Hadir';
      case AttendanceStatus.late:
        return 'Terlambat';
      case AttendanceStatus.leave:
        return 'Izin/Cuti';
      case AttendanceStatus.absent:
        return 'Belum Absen';
    }
  }

  String _groupLabel(WorkerGroup group) {
    switch (group) {
      case WorkerGroup.all:
        return 'Semua';
      case WorkerGroup.seller:
        return 'Seller';
      case WorkerGroup.matrix:
        return 'Matrix';
    }
  }

  bool _hasUidAttendance(AttendanceRecord r) =>
      r.checkInTime != null && r.checkInTime!.trim().isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    final sellerCount =
        widget.records.where((r) => r.group == WorkerGroup.seller).length;
    final matrixCount =
        widget.records.where((r) => r.group == WorkerGroup.matrix).length;
    final checkedInUidRecords =
        widget.records.where(_hasUidAttendance).toList();

    final q = _searchQuery.trim().toLowerCase();
    final filtered = widget.records.where((r) {
      if (widget.selectedGroup != WorkerGroup.all &&
          r.group != widget.selectedGroup) {
        return false;
      }
      if (widget.selectedStatus != null && r.status != widget.selectedStatus) {
        return false;
      }
      if (widget.onlyCheckedInUid && !_hasUidAttendance(r)) {
        return false;
      }
      if (q.isNotEmpty) {
        final matchUid = r.workerId.toLowerCase().contains(q);
        final matchName = r.workerName.toLowerCase().contains(q);
        final matchRole = r.roleTitle.toLowerCase().contains(q);
        final matchLoc = r.locationLabel.toLowerCase().contains(q);
        if (!matchUid && !matchName && !matchRole && !matchLoc) {
          return false;
        }
      }
      return true;
    }).toList();

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: widget.onRefresh ?? () async {},
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
          children: [
            if (widget.isSearching) ...[
              TextField(
                autofocus: true,
                onChanged: (value) => setState(() => _searchQuery = value),
                decoration: const InputDecoration(
                  hintText: 'Cari UID, nama karyawan, jabatan, atau lokasi...',
                  prefixIcon: Icon(Icons.badge_outlined),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
            ],
            Row(
              children: [
                Expanded(
                  child: _SummaryBox(
                    label: 'Pekerja Seller',
                    value: '$sellerCount org',
                    color: scheme.primary,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _SummaryBox(
                    label: 'Pekerja Matrix',
                    value: '$matrixCount org',
                    color: Colors.teal,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _SummaryBox(
                    label: 'UID Absen',
                    value: '${checkedInUidRecords.length}/${widget.records.length}',
                    color: Colors.green.shade700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SegmentedButton<WorkerGroup>(
              segments: const [
                ButtonSegment(
                  value: WorkerGroup.all,
                  icon: Icon(Icons.groups_outlined),
                  label: Text('Semua'),
                ),
                ButtonSegment(
                  value: WorkerGroup.seller,
                  icon: Icon(Icons.storefront_outlined),
                  label: Text('Seller'),
                ),
                ButtonSegment(
                  value: WorkerGroup.matrix,
                  icon: Icon(Icons.hub_outlined),
                  label: Text('Matrix'),
                ),
              ],
              selected: {widget.selectedGroup},
              onSelectionChanged: (sel) => widget.onGroupChanged(sel.first),
            ),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  FilterChip(
                    label: const Text('UID Sudah Absen'),
                    selected: widget.onlyCheckedInUid,
                    avatar: const Icon(Icons.verified_user_outlined, size: 16),
                    onSelected: (selected) =>
                        widget.onOnlyCheckedInUidChanged?.call(selected),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('Semua Status'),
                    selected: widget.selectedStatus == null,
                    onSelected: (_) => widget.onStatusChanged(null),
                  ),
                  const SizedBox(width: 8),
                  for (final st in AttendanceStatus.values) ...[
                    ChoiceChip(
                      label: Text(_statusLabel(st)),
                      selected: widget.selectedStatus == st,
                      onSelected: (_) => widget.onStatusChanged(st),
                    ),
                    const SizedBox(width: 8),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
            if (filtered.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(
                  child: Text('Belum ada data kehadiran UID yang cocok.'),
                ),
              )
            else
              for (final r in filtered)
                Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => widget.onSelectRecord?.call(r),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      r.workerName,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 15.5,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    InkWell(
                                      onTap: () async {
                                        await Clipboard.setData(
                                          ClipboardData(text: r.workerId),
                                        );
                                        if (!context.mounted) return;
                                        ScaffoldMessenger.of(context)
                                          ..hideCurrentSnackBar()
                                          ..showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                'UID ${r.workerId} disalin',
                                              ),
                                            ),
                                          );
                                      },
                                      child: Text(
                                        'UID: ${r.workerId}',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: scheme.primary,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      '${_groupLabel(r.group)} • ${r.roleTitle}',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: scheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Chip(label: Text(_statusLabel(r.status))),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${r.locationLabel} • ${r.shiftLabel}',
                            style: const TextStyle(fontSize: 12.5),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Masuk: ${r.checkInTime ?? '-'} • Pulang: ${r.checkOutTime ?? '-'} • Geofence: ${r.isVerifiedByLocation ? 'Valid' : 'Perlu cek'}',
                            style: TextStyle(
                              fontSize: 12,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          if (r.notes.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(
                              r.notes,
                              style: const TextStyle(fontSize: 12.5),
                            ),
                          ],
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              if (r.checkInTime == null)
                                FilledButton.tonal(
                                  onPressed: () => widget.onToggleAttendance(
                                    r,
                                    isCheckOut: false,
                                  ),
                                  child: const Text('Check-in'),
                                )
                              else if (r.checkOutTime == null)
                                OutlinedButton(
                                  onPressed: () => widget.onToggleAttendance(
                                    r,
                                    isCheckOut: true,
                                  ),
                                  child: const Text('Check-out'),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

class _SummaryBox extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _SummaryBox({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 15,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(label, style: const TextStyle(fontSize: 11)),
          ],
        ),
      ),
    );
  }
}
