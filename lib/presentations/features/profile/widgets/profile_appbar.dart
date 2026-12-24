import 'package:flutter/material.dart';

class ProfileAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final bool isEditing;
  final bool isBusy;
  final bool canEditPersonal;
  final bool canEditOrganization;
  final VoidCallback onToggleEdit;
  final VoidCallback? onOpenCompanyProfile;
  final VoidCallback? onRefresh;
  final VoidCallback? onExportTelemetry;

  const ProfileAppBar({
    super.key,
    this.title = 'Profil Pengguna',
    required this.isEditing,
    this.isBusy = false,
    this.canEditPersonal = false,
    this.canEditOrganization = false,
    required this.onToggleEdit,
    this.onOpenCompanyProfile,
    this.onRefresh,
    this.onExportTelemetry, required Null Function() onEditPressed,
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
        style: const TextStyle(
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
        ),
      ),
      actions: [
          IconButton(
            tooltip: 'Profil Perusahaan',
            onPressed: isBusy ? null : onOpenCompanyProfile,
            icon: const Icon(Icons.apartment_rounded),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: FilledButton.tonalIcon(
              onPressed: isBusy ? null : onToggleEdit,
              icon: Icon(
                isEditing ? Icons.close_rounded : Icons.edit_rounded,
                size: 18,
              ),
              label: Text('Batal'),
              style: FilledButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 12),
              ),
            ),
          ),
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
