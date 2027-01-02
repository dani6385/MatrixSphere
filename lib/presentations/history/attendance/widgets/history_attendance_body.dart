import 'package:flutter/material.dart';

enum AttendanceStatus {
  all('all', 'Semua'),
  present('present', 'Hadir'),
  late('late', 'Terlambat'),
  absent('absent', 'Alpa'),
  leave('leave', 'Izin/Cuti');

  final String key;
  final String label;

  const AttendanceStatus(this.key, this.label);

  static AttendanceStatus fromRaw(String? raw) {
    final normalized = (raw ?? '').trim().toLowerCase();
    for (final s in AttendanceStatus.values) {
      if (s.key == normalized || s.name.toLowerCase() == normalized) {
        return s;
      }
    }
    return AttendanceStatus.present;
  }
}

class AttendanceHistoryItem {
  final String id;
  final String dateLabel;
  final String checkInTime;
  final String checkOutTime;
  final String location;
  final AttendanceStatus status;
  final String? note;

  const AttendanceHistoryItem({
    required this.id,
    required this.dateLabel,
    this.checkInTime = '-',
    this.checkOutTime = '-',
    this.location = '-',
    this.status = AttendanceStatus.present,
    this.note,
  });
}

class HistoryAttendanceBody extends StatelessWidget {
  final List<AttendanceHistoryItem> items;
  final AttendanceStatus selectedFilter;
  final bool isLoading;
  final String? errorMessage;
  final Future<void> Function() onRefresh;
  final ValueChanged<AttendanceStatus> onFilterChanged;
  final ValueChanged<AttendanceHistoryItem>? onTapItem;

  const HistoryAttendanceBody({
    super.key,
    required this.items,
    required this.selectedFilter,
    required this.isLoading,
    this.errorMessage,
    required this.onRefresh,
    required this.onFilterChanged,
    this.onTapItem,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final presentCount =
        items.where((e) => e.status == AttendanceStatus.present).length;
    final lateCount =
        items.where((e) => e.status == AttendanceStatus.late).length;
    final absentCount =
        items.where((e) => e.status == AttendanceStatus.absent).length;
    final leaveCount =
        items.where((e) => e.status == AttendanceStatus.leave).length;

    final filteredItems = selectedFilter == AttendanceStatus.all
        ? items
        : items.where((e) => e.status == selectedFilter).toList();

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          16,
          12,
          16,
          32 + MediaQuery.viewPaddingOf(context).bottom,
        ),
        children: [
          // Ringkasan statistik
          Row(
            children: [
              Expanded(
                child: _SummaryStatCard(
                  label: 'Hadir',
                  count: presentCount,
                  color: Colors.green.shade600,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _SummaryStatCard(
                  label: 'Terlambat',
                  count: lateCount,
                  color: Colors.orange.shade700,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _SummaryStatCard(
                  label: 'Izin',
                  count: leaveCount,
                  color: colorScheme.primary,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _SummaryStatCard(
                  label: 'Alpa',
                  count: absentCount,
                  color: colorScheme.error,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Filter status
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final filter in AttendanceStatus.values) ...[
                  ChoiceChip(
                    label: Text(filter.label),
                    selected: selectedFilter == filter,
                    onSelected: (_) => onFilterChanged(filter),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),

          if (errorMessage != null && errorMessage!.trim().isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colorScheme.errorContainer.withValues(alpha: 0.72),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                errorMessage!.trim(),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onErrorContainer,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],

          if (filteredItems.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 48),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.event_busy_outlined,
                    size: 48,
                    color: colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Belum ada riwayat absensi',
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            )
          else
            for (final item in filteredItems) ...[
              _AttendanceCard(
                item: item,
                onTap: onTapItem != null ? () => onTapItem!(item) : null,
              ),
              const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }
}

class _SummaryStatCard extends StatelessWidget {
  final String label;
  final int count;
  final Color color;

  const _SummaryStatCard({
    required this.label,
    required this.count,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Column(
        children: [
          Text(
            count.toString(),
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelSmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _AttendanceCard extends StatelessWidget {
  final AttendanceHistoryItem item;
  final VoidCallback? onTap;

  const _AttendanceCard({required this.item, this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    Color statusColor;
    switch (item.status) {
      case AttendanceStatus.present:
        statusColor = Colors.green.shade600;
      case AttendanceStatus.late:
        statusColor = Colors.orange.shade700;
      case AttendanceStatus.leave:
        statusColor = colorScheme.primary;
      case AttendanceStatus.absent:
      case AttendanceStatus.all:
        statusColor = colorScheme.error;
    }

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      item.dateLabel,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      item.status.label,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: statusColor,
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
                    Icons.login_rounded,
                    size: 16,
                    color: colorScheme.primary,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Masuk: ${item.checkInTime}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Icon(
                    Icons.logout_rounded,
                    size: 16,
                    color: colorScheme.secondary,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Pulang: ${item.checkOutTime}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              if (item.location.isNotEmpty && item.location != '-') ...[
                const SizedBox(height: 6),
                Row(
                  children: [
                    Icon(
                      Icons.location_on_outlined,
                      size: 15,
                      color: colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        item.location,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              if (item.note != null && item.note!.trim().isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  item.note!.trim(),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
