import 'package:flutter/material.dart';
import 'package:shared_services/shared_services.dart';

class ProfileAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final bool isEditing;
  final bool isBusy;
  final PortalAccessPolicy? policy;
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
    this.policy,
    this.canEditPersonal = false,
    this.canEditOrganization = false,
    required this.onToggleEdit,
    this.onOpenCompanyProfile,
    this.onRefresh,
    this.onExportTelemetry,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final effectivePersonal = policy?.canEditPersonalProfile ?? canEditPersonal;
    final effectiveOrganization =
        policy?.canEditOrganizationMembers ?? canEditOrganization;
    final effectiveCompany =
        policy?.canEditCompanyProfile ?? effectiveOrganization;
    final effectiveExport = policy?.canExportTelemetry ?? true;

    final showEditButton = effectivePersonal || effectiveOrganization;
    final editLabel = effectivePersonal ? 'Edit' : 'Edit Divisi';
    final showExport = effectiveExport && onExportTelemetry != null;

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
        if (effectiveCompany && onOpenCompanyProfile != null)
          IconButton(
            tooltip: 'Profil Perusahaan',
            onPressed: isBusy ? null : onOpenCompanyProfile,
            icon: const Icon(Icons.apartment_rounded),
          ),
        if (showEditButton)
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: FilledButton.tonalIcon(
              onPressed: isBusy ? null : onToggleEdit,
              icon: Icon(
                isEditing ? Icons.close_rounded : Icons.edit_rounded,
                size: 18,
              ),
              label: Text(isEditing ? 'Batal' : editLabel),
              style: FilledButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 12),
              ),
            ),
          ),
        if (onRefresh != null || showExport)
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
              if (showExport)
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
