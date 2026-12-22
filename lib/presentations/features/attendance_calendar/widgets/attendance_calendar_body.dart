import 'package:flutter/material.dart';
import 'attendance_calendar_data.dart';

class AttendanceCalendarBody extends StatefulWidget {
  final DateTime focusedMonth;
  final DateTime selectedDate;
  final List<AttendanceCalendarRecord> records;
  final bool showLegend;
  final ValueChanged<DateTime> onDateSelected;
  final ValueChanged<AttendanceCalendarRecord>? onRecordTap;
  final Future<void> Function()? onRefresh;

  const AttendanceCalendarBody({
    super.key,
    required this.focusedMonth,
    required this.selectedDate,
    required this.records,
    this.showLegend = true,
    required this.onDateSelected,
    this.onRecordTap,
    this.onRefresh,
  });

  @override
  State<AttendanceCalendarBody> createState() => _AttendanceCalendarBodyState();
}

class _AttendanceCalendarBodyState extends State<AttendanceCalendarBody> {
  AttendanceCalendarStatus? _filterStatus;

  DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  Map<DateTime, List<AttendanceCalendarRecord>> get _recordsByDay {
    final map = <DateTime, List<AttendanceCalendarRecord>>{};
    for (final rec in widget.records) {
      final key = _dateOnly(rec.date);
      map.putIfAbsent(key, () => []).add(rec);
    }
    return map;
  }

  List<AttendanceCalendarRecord> get _selectedDayRecords {
    final dayRecords = _recordsByDay[_dateOnly(widget.selectedDate)] ?? const [];
    if (_filterStatus == null) return dayRecords;
    return dayRecords.where((r) => r.status == _filterStatus).toList();
  }

  (String label, Color color) _statusMeta(
    AttendanceCalendarStatus status,
    ColorScheme scheme,
  ) {
    switch (status) {
      case AttendanceCalendarStatus.present:
        return ('Hadir', Colors.green);
      case AttendanceCalendarStatus.late:
        return ('Terlambat', Colors.orange);
      case AttendanceCalendarStatus.leave:
        return ('Izin/Cuti', Colors.blue);
      case AttendanceCalendarStatus.absent:
        return ('Alfa', scheme.error);
      case AttendanceCalendarStatus.holiday:
        return ('Libur', Colors.purple);
    }
  }

  AttendanceCalendarStatus? _dominantStatus(
    List<AttendanceCalendarRecord> dayRecords,
  ) {
    if (dayRecords.isEmpty) return null;
    const priority = [
      AttendanceCalendarStatus.absent,
      AttendanceCalendarStatus.late,
      AttendanceCalendarStatus.leave,
      AttendanceCalendarStatus.present,
      AttendanceCalendarStatus.holiday,
    ];
    for (final status in priority) {
      if (dayRecords.any((r) => r.status == status)) return status;
    }
    return dayRecords.first.status;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final today = _dateOnly(DateTime.now());
    final selected = _dateOnly(widget.selectedDate);
    final firstOfMonth = DateTime(
      widget.focusedMonth.year,
      widget.focusedMonth.month,
      1,
    );
    final daysInMonth = DateTime(
      widget.focusedMonth.year,
      widget.focusedMonth.month + 1,
      0,
    ).day;
    // Senin = 1 .. Minggu = 7 -> offset 0..6
    final leadingBlanks = firstOfMonth.weekday - 1;
    final totalCells = leadingBlanks + daysInMonth;
    final grouped = _recordsByDay;
    final dayRecords = _selectedDayRecords;

    const dayHeaders = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];

    return RefreshIndicator(
      onRefresh: widget.onRefresh ?? () async {},
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          // Kartu Kalender Bulanan
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  Row(
                    children: [
                      for (var i = 0; i < dayHeaders.length; i++)
                        Expanded(
                          child: Center(
                            child: Text(
                              dayHeaders[i],
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: i >= 5
                                    ? scheme.error.withValues(alpha: 0.85)
                                    : scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: totalCells,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 7,
                      mainAxisSpacing: 4,
                      crossAxisSpacing: 4,
                      childAspectRatio: 0.92,
                    ),
                    itemBuilder: (context, index) {
                      if (index < leadingBlanks) {
                        return const SizedBox.shrink();
                      }
                      final dayNumber = index - leadingBlanks + 1;
                      final cellDate = DateTime(
                        widget.focusedMonth.year,
                        widget.focusedMonth.month,
                        dayNumber,
                      );
                      final isSelected = cellDate == selected;
                      final isToday = cellDate == today;
                      final recs = grouped[cellDate] ?? const [];
                      final dominant = _dominantStatus(recs);
                      final dotColor = dominant == null
                          ? null
                          : _statusMeta(dominant, scheme).$2;

                      return InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () => widget.onDateSelected(cellDate),
                        child: Container(
                          decoration: BoxDecoration(
                            color: isSelected
                                ? scheme.primary
                                : (isToday
                                    ? scheme.primaryContainer.withValues(
                                        alpha: 0.45,
                                      )
                                    : null),
                            borderRadius: BorderRadius.circular(10),
                            border: isToday && !isSelected
                                ? Border.all(color: scheme.primary)
                                : null,
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                '$dayNumber',
                                style: TextStyle(
                                  fontWeight: isSelected || isToday
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: isSelected
                                      ? scheme.onPrimary
                                      : scheme.onSurface,
                                ),
                              ),
                              const SizedBox(height: 3),
                              if (dotColor != null)
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? scheme.onPrimary
                                        : dotColor,
                                    shape: BoxShape.circle,
                                  ),
                                )
                              else
                                const SizedBox(height: 6),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),

          // Legenda status
          if (widget.showLegend) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 12,
              runSpacing: 6,
              children: [
                for (final status in AttendanceCalendarStatus.values)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 9,
                        height: 9,
                        decoration: BoxDecoration(
                          color: _statusMeta(status, scheme).$2,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        _statusMeta(status, scheme).$1,
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                    ],
                  ),
              ],
            ),
          ],

          const SizedBox(height: 14),

          // Header tanggal terpilih & filter
          Row(
            children: [
              Expanded(
                child: Text(
                  'Detail ${selected.day.toString().padLeft(2, '0')}/${selected.month.toString().padLeft(2, '0')}/${selected.year}',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
              Text(
                '${dayRecords.length} catatan',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ChoiceChip(
                  label: const Text('Semua'),
                  selected: _filterStatus == null,
                  onSelected: (_) => setState(() => _filterStatus = null),
                ),
                const SizedBox(width: 8),
                for (final status in AttendanceCalendarStatus.values) ...[
                  ChoiceChip(
                    label: Text(_statusMeta(status, scheme).$1),
                    selected: _filterStatus == status,
                    onSelected: (_) => setState(
                      () => _filterStatus =
                          _filterStatus == status ? null : status,
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),

          const SizedBox(height: 10),

          if (dayRecords.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Center(
                  child: Text(
                    'Tidak ada catatan absensi pada tanggal ini.',
                    style: TextStyle(color: scheme.onSurfaceVariant),
                  ),
                ),
              ),
            )
          else
            ...dayRecords.map((rec) {
              final (label, color) = _statusMeta(rec.status, scheme);
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  onTap: widget.onRecordTap == null
                      ? null
                      : () => widget.onRecordTap!(rec),
                  leading: CircleAvatar(
                    backgroundColor: color.withValues(alpha: 0.14),
                    child: Text(
                      rec.workerName.isNotEmpty
                          ? rec.workerName[0].toUpperCase()
                          : '?',
                      style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  title: Text(
                    rec.workerName,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    '${rec.workerId} • Masuk ${rec.checkIn} • Pulang ${rec.checkOut ?? '--:--'}\n${rec.shiftLabel}',
                  ),
                  isThreeLine: true,
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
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
                ),
              );
            }),
        ],
      ),
    );
  }
}
