import 'package:flutter/material.dart';

class AboutCompanyInfo {
  final String name;
  final String tagline;
  final String description;
  final String? logoUrl;
  final String? bannerUrl;
  final String appVersion;
  final String buildNumber;

  const AboutCompanyInfo({
    this.name = 'MatrixSphere',
    this.tagline = 'Pusat Administrasi, Operasional & Ekosistem Terpadu',
    this.description =
        'MatrixSphere mengelola kontrol akses berbasis peran (RBAC), '
        'riwayat kehadiran, manajemen pekerja, profil perusahaan, serta '
        'telemetri audit untuk ekosistem Shop Sphere dan Seller Sphere.',
    this.logoUrl,
    this.bannerUrl,
    this.appVersion = '1.0.0',
    this.buildNumber = '1',
  });
}

class AboutMatrixSphereBody extends StatelessWidget {
  final AboutCompanyInfo info;
  final bool isLoading;
  final String? errorMessage;
  final Future<void> Function() onRefresh;
  final VoidCallback? onOpenCompanyProfile;
  final VoidCallback? onOpenHelpCenter;

  const AboutMatrixSphereBody({
    super.key,
    required this.info,
    required this.isLoading,
    this.errorMessage,
    required this.onRefresh,
    this.onOpenCompanyProfile,
    this.onOpenHelpCenter,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 36),
        children: [
          Card(
            elevation: 0,
            clipBehavior: Clip.antiAlias,
            color: colorScheme.surfaceContainerLow,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(
                color: colorScheme.outlineVariant.withValues(alpha: 0.55),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  height: 132,
                  width: double.infinity,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              colorScheme.primary,
                              colorScheme.tertiary,
                            ],
                          ),
                        ),
                        child: (info.bannerUrl != null &&
                                info.bannerUrl!.isNotEmpty)
                            ? Image.network(
                                info.bannerUrl!,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) =>
                                    const SizedBox.shrink(),
                              )
                            : null,
                      ),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.black.withValues(alpha: 0.12),
                              Colors.black.withValues(alpha: 0.65),
                            ],
                          ),
                        ),
                      ),
                      Positioned(
                        left: 16,
                        bottom: 14,
                        child: Row(
                          children: [
                            Container(
                              width: 56,
                              height: 56,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: colorScheme.primaryContainer,
                                border: Border.all(
                                  color: Colors.white,
                                  width: 2,
                                ),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: (info.logoUrl != null &&
                                      info.logoUrl!.isNotEmpty)
                                  ? Image.network(
                                      info.logoUrl!,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, _, _) => Icon(
                                        Icons.hub_rounded,
                                        color: colorScheme.onPrimaryContainer,
                                      ),
                                    )
                                  : Icon(
                                      Icons.hub_rounded,
                                      color: colorScheme.onPrimaryContainer,
                                    ),
                            ),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  info.name,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  info.tagline,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: Colors.white.withValues(alpha: 0.9),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    info.description,
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
              ],
            ),
          ),
          if (errorMessage != null && errorMessage!.trim().isNotEmpty) ...[
            const SizedBox(height: 12),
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
          ],
          const SizedBox(height: 18),
          Text(
            'Informasi Sistem',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Card(
            elevation: 0,
            margin: EdgeInsets.zero,
            color: colorScheme.surfaceContainerLow,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: BorderSide(
                color: colorScheme.outlineVariant.withValues(alpha: 0.55),
              ),
            ),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.verified_outlined),
                  title: const Text('Versi Aplikasi'),
                  trailing: Text('${info.appVersion} (${info.buildNumber})'),
                ),
                const Divider(height: 1, indent: 56),
                ListTile(
                  leading: const Icon(Icons.storage_outlined),
                  title: const Text('Sumber Profil Perusahaan'),
                  trailing: const Text('company_profile'),
                ),
                if (onOpenCompanyProfile != null) ...[
                  const Divider(height: 1, indent: 56),
                  ListTile(
                    leading: const Icon(Icons.apartment_rounded),
                    title: const Text('Buka Profil Perusahaan'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: onOpenCompanyProfile,
                  ),
                ],
                if (onOpenHelpCenter != null) ...[
                  const Divider(height: 1, indent: 56),
                  ListTile(
                    leading: const Icon(Icons.help_outline_rounded),
                    title: const Text('Pusat Bantuan'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: onOpenHelpCenter,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
