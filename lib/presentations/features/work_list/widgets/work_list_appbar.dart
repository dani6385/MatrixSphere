import 'package:flutter/material.dart';

class WorkListAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final String? subtitle;
  final bool isBusy;
  final bool canAddWorker;
  final VoidCallback? onRefresh;
  final VoidCallback? onScanQrAddWorker;
  final VoidCallback? onOpenManagement;

  const WorkListAppBar({
    super.key,
    this.title = 'Daftar Pekerja',
    this.subtitle,
    this.isBusy = false,
    this.canAddWorker = true,
    this.onRefresh,
    this.onScanQrAddWorker,
    this.onOpenManagement,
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
        if (canAddWorker && onScanQrAddWorker != null)
          IconButton(
            tooltip: 'Tambah pekerja (Scan QR)',
            onPressed: isBusy ? null : onScanQrAddWorker,
            icon: const Icon(Icons.qr_code_scanner_rounded),
          ),
        if (onRefresh != null)
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: isBusy ? null : onRefresh,
            icon: const Icon(Icons.refresh_rounded),
          ),
        if (onOpenManagement != null)
          PopupMenuButton<String>(
            enabled: !isBusy,
            onSelected: (value) {
              if (value == 'management') onOpenManagement?.call();
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'management',
                child: ListTile(
                  leading: Icon(Icons.admin_panel_settings_outlined),
                  title: Text('Approval & Akses UID'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
      ],
    );
  }
}
