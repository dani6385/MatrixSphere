import 'package:flutter/material.dart';
import 'attendance_history_data.dart';

class AttendanceHistoryBody extends StatefulWidget {
  final List<AttendanceHistoryItem> records;
  final String searchQuery;
  final DateTimeRange? dateRange;
  final Future<void> Function()? onRefresh;
  final VoidCallback? onClearDateRange;
  final ValueChanged<AttendanceHistoryItem>? onItemTap;

  const AttendanceHistoryBody({
    super.key,
    required this.records,
    this.searchQuery = '',
    this.dateRange,
    this.onRefresh,
    this.onClearDateRange,
    this.onItemTap,
  });

  @override
  State<AttendanceHistoryBody> createState() => _AttendanceHistoryBodyState();
}

class _AttendanceHistoryBodyState extends State<AttendanceHistoryBody> {
  AttendanceStatus? _selectedStatus;

  List<AttendanceHistoryItem> get _filteredRecords {
    final q = widget.searchQuery.trim().toLowerCase();
    final range = widget.dateRange;

    final list = widget.records.where((item) {
      if (_selectedStatus != null && item.status != _selectedStatus) {
        return false;
      }
      if (range != null) {
        final day = DateTime(item.date.year, item.date.month, item.date.day);
        final start = DateTime(
          range.start.year,
          range.start.month,
          range.start.day,
        );
        final end = DateTime(range.end.year, range.end.month, range.end.day);
        if (day.isBefore(start) || day.isAfter(end)) return false;
      }
      if (q.isEmpty) return true;
      return item.workerName.toLowerCase().contains(q) ||
          item.workerId.toLowerCase().contains(q) ||
          item.department.toLowerCase().contains(q) ||
          item.locationLabel.toLowerCase().contains(q) ||
          (item.note?.toLowerCase().contains(q) ?? false);
    }).toList();

    list.sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  int _countStatus(AttendanceStatus status) =>
      widget.records.where((r) => r.status == status).length;

  (String label, Color color, IconData icon) _statusMeta(
    AttendanceStatus status,
    ColorScheme scheme,
  ) {
    switch (status) {
      case AttendanceStatus.present:
        return ('Hadir', Colors.green, Icons.check_circle_outline);
      case AttendanceStatus.late:
        return ('Terlambat', Colors.orange, Icons.schedule);
      case AttendanceStatus.leave:
        return ('Izin / Cuti', Colors.blue, Icons.event_note_outlined);
      case AttendanceStatus.absent:
        return ('Alfa', scheme.error, Icons.cancel_outlined);
    }
  }

  String _formatDate(DateTime d) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
      'Jul', 'Agt', 'Sep', 'Okt', 'Nov', 'Des',
    ];
    final day = d.day.toString().padLeft(2, '0');
    return '$day ${months[d.month - 1]} ${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final filtered = _filteredRecords;

    // Kelompokkan per tanggal untuk section header
    final List<Object> rows = [];
    String? lastDateKey;
    for (final item in filtered) {
      final key = '${item.date.year}-${item.date.month}-${item.date.day}';
      if (key != lastDateKey) {
        rows.add(_formatDate(item.date));
        lastDateKey = key;
      }
      rows.add(item);
    }

    return RefreshIndicator(
      onRefresh: widget.onRefresh ?? () async {},
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          // Ringkasan KPI
          Row(
            children: [
              Expanded(
                child: _KpiTile(
                  label: 'Hadir',
                  value: '${_countStatus(AttendanceStatus.present)}',
                  color: Colors.green,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _KpiTile(
                  label: 'Terlambat',
                  value: '${_countStatus(AttendanceStatus.late)}',
                  color: Colors.orange,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _KpiTile(
                  label: 'Izin/Cuti',
                  value: '${_countStatus(AttendanceStatus.leave)}',
                  color: Colors.blue,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _KpiTile(
                  label: 'Alfa',
                  value: '${_countStatus(AttendanceStatus.absent)}',
                  color: scheme.error,
                ),
              ),
            ],
          ),

          // Badge rentang tanggal aktif
          if (widget.dateRange != null) ...[
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerLeft,
              child: InputChip(
                avatar: const Icon(Icons.date_range, size: 16),
                label: Text(
                  '${_formatDate(widget.dateRange!.start)} – ${_formatDate(widget.dateRange!.end)}',
                ),
                onDeleted: widget.onClearDateRange,
              ),
            ),
          ],

          const SizedBox(height: 10),

          // Filter Status
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ChoiceChip(
                  label: Text('Semua (${widget.records.length})'),
                  selected: _selectedStatus == null,
                  onSelected: (_) => setState(() => _selectedStatus = null),
                ),
                const SizedBox(width: 8),
                for (final status in AttendanceStatus.values) ...[
                  ChoiceChip(
                    label: Text(_statusMeta(status, scheme).$1),
                    selected: _selectedStatus == status,
                    onSelected: (_) => setState(
                      () => _selectedStatus =
                          _selectedStatus == status ? null : status,
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),

          const SizedBox(height: 8),

          if (rows.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 56),
              child: Column(
                children: [
                  Icon(
                    Icons.history_toggle_off,
                    size: 52,
                    color: scheme.onSurfaceVariant,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Tidak ada riwayat absensi yang sesuai.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                  ),
                ],
              ),
            )
          else
            ...rows.map((entry) {
              if (entry is String) {
                return Padding(
                  padding: const EdgeInsets.fromLTRB(4, 14, 4, 6),
                  child: Text(
                    entry.toUpperCase(),
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                        ),
                  ),
                );
              }

              final item = entry as AttendanceHistoryItem;
              final (label, color, icon) = _statusMeta(item.status, scheme);

              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: widget.onItemTap == null
                      ? null
                      : () => widget.onItemTap!(item),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 18,
                              backgroundColor: color.withValues(alpha: 0.14),
                              child: Icon(icon, size: 20, color: color),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.workerName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 15,
                                    ),
                                  ),
                                  Text(
                                    '${item.workerId} • ${item.department}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(
                                          color: scheme.onSurfaceVariant,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: color.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                label,
                                style: TextStyle(
                                  color: color,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Icon(
                              Icons.login,
                              size: 15,
                              color: scheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Masuk ${item.checkIn}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const SizedBox(width: 14),
                            Icon(
                              Icons.logout,
                              size: 15,
                              color: scheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Pulang ${item.checkOut ?? '--:--'}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${item.shiftLabel} • ${item.locationLabel}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                        ),
                        if (item.note != null && item.note!.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            'Catatan: ${item.note}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _KpiTile extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _KpiTile({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: scheme.onSurfaceVariant,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
