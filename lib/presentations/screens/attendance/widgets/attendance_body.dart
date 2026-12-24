
import 'package:flutter/material.dart';
import 'package:matrix_sphere/presentations/screens/attendance/data/attendance_data.dart';

class AttendanceBody extends StatefulWidget {
  final List<AttendanceRecord> records;
  final WorkerGroup selectedGroup;
  final AttendanceStatus? selectedStatus;
  final ValueChanged<WorkerGroup> onGroupChanged;
  final ValueChanged<AttendanceStatus?> onStatusChanged;
  final void Function(AttendanceRecord record, {required bool isCheckOut})
      onToggleAttendance;
  final Future<void> Function()? onRefresh;

  const AttendanceBody({
    super.key,
    required this.records,
    this.selectedGroup = WorkerGroup.all,
    this.selectedStatus,
    required this.onGroupChanged,
    required this.onStatusChanged,
    required this.onToggleAttendance,
    this.onRefresh,
  });

  @override
  State<AttendanceBody> createState() => _AttendanceBodyState();
}

class _AttendanceBodyState extends State<AttendanceBody> {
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

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    final sellerCount =
        widget.records.where((r) => r.group == WorkerGroup.seller).length;
    final matrixCount =
        widget.records.where((r) => r.group == WorkerGroup.matrix).length;
    final presentCount = widget.records
        .where(
          (r) =>
              r.status == AttendanceStatus.present ||
              r.status == AttendanceStatus.late,
        )
        .length;

    final filtered = widget.records.where((r) {
      if (widget.selectedGroup != WorkerGroup.all &&
          r.group != widget.selectedGroup) {
        return false;
      }
      if (widget.selectedStatus != null && r.status != widget.selectedStatus) {
        return false;
      }
      return true;
    }).toList();

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: widget.onRefresh ?? () async {},
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
          children: [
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
                    label: 'Hadir Hari Ini',
                    value: '$presentCount/${widget.records.length}',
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
            for (final r in filtered)
              Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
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
                        Text(r.notes, style: const TextStyle(fontSize: 12.5)),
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
