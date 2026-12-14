// lib/presentations/features/history/attendance/widgets/history_attendance_body.dart
import 'package:flutter/material.dart';

/// Model data sederhana untuk riwayat absensi.
/// Sesuaikan dengan model yang sudah ada di project kamu.
class AttendanceHistoryItem {
  final String id;
  final DateTime date;
  final String checkInTime;
  final String? checkOutTime;
  final String status; // Contoh: 'Hadir', 'Terlambat', 'Izin', 'Alpha'
  final String? location;
  final String? note;

  const AttendanceHistoryItem({
    required this.id,
    required this.date,
    required this.checkInTime,
    this.checkOutTime,
    required this.status,
    this.location,
    this.note,
  });
}

class HistoryAttendanceBody extends StatelessWidget {
  final List<AttendanceHistoryItem> items;
  final bool isLoading;
  final String? errorMessage;
  final Future<void> Function()? onRefresh;
  final ValueChanged<AttendanceHistoryItem>? onItemTap;

  const HistoryAttendanceBody({
    super.key,
    required this.items,
    this.isLoading = false,
    this.errorMessage,
    this.onRefresh,
    this.onItemTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (isLoading && items.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (errorMessage != null && items.isEmpty) {
      return _buildErrorState(theme);
    }

    if (items.isEmpty) {
      return _buildEmptyState(theme);
    }

    final content = ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final item = items[index];
        return _AttendanceHistoryCard(
          item: item,
          onTap: onItemTap != null ? () => onItemTap!(item) : null,
        );
      },
    );

    if (onRefresh != null) {
      return RefreshIndicator(
        onRefresh: onRefresh!,
        child: content,
      );
    }

    return content;
  }

  Widget _buildEmptyState(ThemeData theme) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.event_busy_outlined,
              size: 56,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 12),
            Text(
              'Belum ada riwayat absensi',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              'Data kehadiran akan tampil di sini setelah kamu melakukan absensi.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(ThemeData theme) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.error_outline,
              size: 56,
              color: theme.colorScheme.error,
            ),
            const SizedBox(height: 12),
            Text(
              'Gagal memuat data',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              errorMessage ?? 'Terjadi kesalahan saat mengambil riwayat absensi.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            if (onRefresh != null) ...[
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () => onRefresh!(),
                icon: const Icon(Icons.refresh),
                label: const Text('Coba Lagi'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _AttendanceHistoryCard extends StatelessWidget {
  final AttendanceHistoryItem item;
  final VoidCallback? onTap;

  const _AttendanceHistoryCard({
    required this.item,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final statusStyle = _resolveStatusStyle(item.status, theme);

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.6),
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _formatDate(item.date),
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: statusStyle.backgroundColor,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      item.status,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: statusStyle.foregroundColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _TimeInfoTile(
                      label: 'Masuk',
                      time: item.checkInTime,
                      icon: Icons.login_rounded,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _TimeInfoTile(
                      label: 'Pulang',
                      time: item.checkOutTime ?? '--:--',
                      icon: Icons.logout_rounded,
                    ),
                  ),
                ],
              ),
              if (item.location != null && item.location!.isNotEmpty) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    Icon(
                      Icons.location_on_outlined,
                      size: 16,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        item.location!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    const weekdays = [
      'Senin',
      'Selasa',
      'Rabu',
      'Kamis',
      'Jumat',
      'Sabtu',
      'Minggu',
    ];
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agt',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    final dayName = weekdays[date.weekday - 1];
    final monthName = months[date.month - 1];
    return '$dayName, ${date.day} $monthName ${date.year}';
  }

  _StatusBadgeStyle _resolveStatusStyle(String status, ThemeData theme) {
    switch (status.toLowerCase()) {
      case 'hadir':
      case 'tepat waktu':
        return _StatusBadgeStyle(
          backgroundColor: Colors.green.withValues(alpha: 0.14),
          foregroundColor: Colors.green.shade800,
        );
      case 'terlambat':
        return _StatusBadgeStyle(
          backgroundColor: Colors.orange.withValues(alpha: 0.16),
          foregroundColor: Colors.orange.shade900,
        );
      case 'izin':
      case 'sakit':
      case 'cuti':
        return _StatusBadgeStyle(
          backgroundColor: Colors.blue.withValues(alpha: 0.14),
          foregroundColor: Colors.blue.shade800,
        );
      case 'alpha':
      case 'tidak hadir':
        return _StatusBadgeStyle(
          backgroundColor: theme.colorScheme.error.withValues(alpha: 0.14),
          foregroundColor: theme.colorScheme.error,
        );
      default:
        return _StatusBadgeStyle(
          backgroundColor: theme.colorScheme.surfaceContainerHighest,
          foregroundColor: theme.colorScheme.onSurfaceVariant,
        );
    }
  }
}

class _TimeInfoTile extends StatelessWidget {
  final String label;
  final String time;
  final IconData icon;

  const _TimeInfoTile({
    required this.label,
    required this.time,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            size: 16,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              Text(
                time,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatusBadgeStyle {
  final Color backgroundColor;
  final Color foregroundColor;

  const _StatusBadgeStyle({
    required this.backgroundColor,
    required this.foregroundColor,
  });
}