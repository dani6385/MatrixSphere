import 'package:flutter/material.dart';

class CompanyAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final bool isEditing;
  final bool isBusy;
  final bool canEdit;
  final VoidCallback onToggleEdit;
  final VoidCallback? onRefresh;
  final VoidCallback? onExportTelemetry;

  const CompanyAppBar({
    super.key,
    this.title = 'Profil Perusahaan',
    required this.isEditing,
    this.isBusy = false,
    this.canEdit = true,
    required this.onToggleEdit,
    this.onRefresh,
    this.onExportTelemetry,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return AppBar(
      elevation: 0,
      scrolledUnderElevation: 2,
      backgroundColor: colorScheme.surface.withValues(alpha: 0.92),
      title: Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.w700, letterSpacing: -0.2),
      ),
      actions: [
        if (canEdit)
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: FilledButton.tonalIcon(
              onPressed: isBusy ? null : onToggleEdit,
              icon: Icon(
                isEditing ? Icons.close_rounded : Icons.edit_rounded,
                size: 18,
              ),
              label: Text(isEditing ? 'Batal' : 'Edit'),
              style: FilledButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 12),
              ),
            ),
          ),
        if (onRefresh != null || onExportTelemetry != null)
          PopupMenuButton<String>(
            enabled: !isBusy,
            onSelected: (value) {
              if (value == 'refresh') onRefresh?.call();
              if (value == 'telemetry') onExportTelemetry?.call();
            },
            itemBuilder: (_) => [
              if (onRefresh != null)
                const PopupMenuItem(
                  value: 'refresh',
                  child: ListTile(
                    leading: Icon(Icons.refresh_rounded),
                    title: Text('Muat Ulang'),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              if (onExportTelemetry != null)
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
