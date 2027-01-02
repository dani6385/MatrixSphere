import 'package:flutter/material.dart';

class HistoryAttendanceAppBar extends StatelessWidget
    implements PreferredSizeWidget {
  final String title;
  final String? subtitle;
  final bool isBusy;
  final bool canExport;
  final VoidCallback? onRefresh;
  final VoidCallback? onPickMonth;
  final VoidCallback? onExport;

  const HistoryAttendanceAppBar({
    super.key,
    this.title = 'Riwayat Absensi',
    this.subtitle,
    this.isBusy = false,
    this.canExport = true,
    this.onRefresh,
    this.onPickMonth,
    this.onExport,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return AppBar(
      elevation: 0,
      scrolledUnderElevation: 2,
      backgroundColor: colorScheme.surface.withValues(alpha: 0.94),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: -0.2,
            ),
          ),
          if (subtitle != null && subtitle!.trim().isNotEmpty)
            Text(
              subtitle!.trim(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
        ],
      ),
      actions: [
        if (onPickMonth != null)
          IconButton(
            tooltip: 'Pilih Bulan',
            onPressed: isBusy ? null : onPickMonth,
            icon: const Icon(Icons.calendar_month_outlined),
          ),
        if (onRefresh != null)
          IconButton(
            tooltip: 'Muat Ulang',
            onPressed: isBusy ? null : onRefresh,
            icon: const Icon(Icons.refresh_rounded),
          ),
        if (canExport && onExport != null)
          IconButton(
            tooltip: 'Unduh Laporan',
            onPressed: isBusy ? null : onExport,
            icon: const Icon(Icons.download_rounded),
          ),
      ],
    );
  }
}
