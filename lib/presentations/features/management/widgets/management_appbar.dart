import 'package:flutter/material.dart';
import 'package:matrix_sphere/presentations/features/management/data/management_data.dart';



class ManagementAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final String? subtitle;
  final bool isBusy;
  final bool canExportTelemetry;
  final ManagementViewMode? viewMode;
  final ValueChanged<ManagementViewMode>? onViewModeChanged;
  final bool showScanQr;
  final VoidCallback? onScanQr;
  final VoidCallback? onRefresh;
  final VoidCallback? onExportTelemetry;
  final VoidCallback? onOpenMonitor;

  const ManagementAppBar({
    super.key,
    this.title = 'Daftar Pekerja',
    this.subtitle,
    this.isBusy = false,
    this.canExportTelemetry = true,
    this.viewMode,
    this.onViewModeChanged,
    this.showScanQr = false,
    this.onScanQr,
    this.onRefresh,
    this.onExportTelemetry,
    this.onOpenMonitor,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final hasViewToggle = viewMode != null && onViewModeChanged != null;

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
        if (hasViewToggle)
          IconButton(
            tooltip: viewMode == ManagementViewMode.list
                ? 'Ubah ke tampilan Grid'
                : 'Ubah ke tampilan List',
            onPressed: isBusy
                ? null
                : () => onViewModeChanged!(
                    viewMode == ManagementViewMode.list
                        ? ManagementViewMode.grid
                        : ManagementViewMode.list,
                  ),
            icon: Icon(
              viewMode == ManagementViewMode.list
                  ? Icons.grid_view_rounded
                  : Icons.view_list_rounded,
            ),
          ),
        if (showScanQr && onScanQr != null)
          IconButton(
            tooltip: 'Scan QR tambah pekerja',
            onPressed: isBusy ? null : onScanQr,
            icon: const Icon(Icons.qr_code_scanner_rounded),
          ),
        if (onRefresh != null)
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: isBusy ? null : onRefresh,
            icon: const Icon(Icons.refresh_rounded),
          ),
        if (onOpenMonitor != null ||
            (canExportTelemetry && onExportTelemetry != null))
          PopupMenuButton<String>(
            enabled: !isBusy,
            onSelected: (value) {
              if (value == 'monitor') onOpenMonitor?.call();
              if (value == 'telemetry') onExportTelemetry?.call();
            },
            itemBuilder: (_) => [
              if (onOpenMonitor != null)
                const PopupMenuItem(
                  value: 'monitor',
                  child: ListTile(
                    leading: Icon(Icons.monitor_heart_outlined),
                    title: Text('Buka Monitor / Troubleshoot'),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              if (canExportTelemetry && onExportTelemetry != null)
                const PopupMenuItem(
                  value: 'telemetry',
                  child: ListTile(
                    leading: Icon(Icons.download_rounded),
                    title: Text('Unduh Telemetri'),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
            ],
          ),
      ],
    );
  }
}
