import 'package:flutter/material.dart';

class SettingAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final String? subtitle;
  final bool isBusy;
  final bool canExportTelemetry;
  final VoidCallback? onRefresh;
  final VoidCallback? onExportTelemetry;
  final VoidCallback? onResetDefaults;

  const SettingAppBar({
    super.key,
    this.title = 'Pengaturan',
    this.subtitle,
    this.isBusy = false,
    this.canExportTelemetry = true,
    this.onRefresh,
    this.onExportTelemetry,
    this.onResetDefaults,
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
        if (onRefresh != null)
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: isBusy ? null : onRefresh,
            icon: const Icon(Icons.refresh_rounded),
          ),
        if ((canExportTelemetry && onExportTelemetry != null) ||
            onResetDefaults != null)
          PopupMenuButton<String>(
            enabled: !isBusy,
            onSelected: (value) {
              if (value == 'telemetry') onExportTelemetry?.call();
              if (value == 'reset') onResetDefaults?.call();
            },
            itemBuilder: (_) => [
              if (canExportTelemetry && onExportTelemetry != null)
                const PopupMenuItem(
                  value: 'telemetry',
                  child: ListTile(
                    leading: Icon(Icons.download_rounded),
                    title: Text('Unduh Telemetri'),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              if (onResetDefaults != null)
                const PopupMenuItem(
                  value: 'reset',
                  child: ListTile(
                    leading: Icon(Icons.restore_rounded),
                    title: Text('Kembalikan Default'),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
            ],
          ),
      ],
    );
  }
}
