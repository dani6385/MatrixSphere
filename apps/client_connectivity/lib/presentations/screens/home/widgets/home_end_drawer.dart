// D:/matrixsphere/apps/client_connectivity/lib/features/home/widgets/home_end_drawer.dart
import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';
import 'package:shared_services/shared_services.dart';

class HomeEndDrawer extends StatefulWidget {
  final String? displayName;
  final String? email;
  final String? role;
  final String? photoUrl;
  final String? bannerUrl;
  final String usersPath;
  final VoidCallback? onOpenProfile;
  final VoidCallback? onOpensettings;

  const HomeEndDrawer({
    super.key,
    this.displayName,
    this.email,
    this.role,
    this.photoUrl,
    this.bannerUrl,
    this.usersPath = 'users',
    this.onOpenProfile,
    this.onOpensettings,
  });

  @override
  State<HomeEndDrawer> createState() => _HomeEndDrawerState();
}

class _HomeEndDrawerState extends State<HomeEndDrawer> {
  bool _isLoadingProfile = false;
  String? _rtdbName;
  String? _rtdbEmail;
  String? _rtdbRole;
  String? _rtdbPhotoUrl;
  String? _rtdbBannerUrl;

  @override
  void initState() {
    super.initState();
    unawaited(_loadProfileFromRtdb());
  }

  Future<void> _loadProfileFromRtdb() async {
    final user = FirebaseAuth.instance.currentUser;
    final uid =
        (user?.uid ?? matrixSessionAuth.shopUid ?? rtdbService.currentUid ?? '')
            .trim();
    if (uid.isEmpty) return;

    if (mounted) {
      setState(() => _isLoadingProfile = true);
    }

    try {
      final raw = await rtdbService.getMap('${widget.usersPath}/$uid');
      if (raw == null || !mounted) return;

      setState(() {
        _rtdbName = (raw['displayName'] ?? raw['display_name'])
            ?.toString()
            .trim();
        _rtdbEmail = raw['email']?.toString().trim();
        _rtdbRole = raw['role']?.toString().trim();
        _rtdbPhotoUrl = (raw['photoUrl'] ?? raw['photo_url'])
            ?.toString()
            .trim();
        _rtdbBannerUrl = (raw['bannerUrl'] ?? raw['banner_url'])
            ?.toString()
            .trim();
      });
    } catch (_) {
      // Tetap gunakan fallback prop / FirebaseAuth / sesi.
    } finally {
      if (mounted) {
        setState(() => _isLoadingProfile = false);
      }
    }
  }

  void _handleOpenProfile() {
    Navigator.of(context).pop();

    if (widget.onOpenProfile != null) {
      widget.onOpenProfile!();
      return;
    }

    unawaited(AppNavigation.pushToUserProfile(context));
  }

  void _handleOpenSettings() {
    Navigator.of(context).pop();

    if (widget.onOpensettings != null) {
      widget.onOpensettings!();
      return;
    }

    unawaited(AppNavigation.pushToSettings<void>(context));
  }

  String? _firstNonEmpty(List<String?> candidates) {
    for (final item in candidates) {
      if (item != null && item.trim().isNotEmpty) return item.trim();
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final authUser = FirebaseAuth.instance.currentUser;

    final bannerUrl = _firstNonEmpty([widget.bannerUrl, _rtdbBannerUrl]);
    final photoUrl = _firstNonEmpty([
      widget.photoUrl,
      _rtdbPhotoUrl,
      authUser?.photoURL,
    ]);
    final displayName =
        _firstNonEmpty([
          widget.displayName,
          _rtdbName,
          authUser?.displayName,
        ]) ??
        'Pengguna Client Connect';
    final role = _firstNonEmpty([widget.role, _rtdbRole]) ?? 'Pelanggan';
    final email =
        _firstNonEmpty([
          widget.email,
          _rtdbEmail,
          authUser?.email,
          matrixSessionAuth.activeUserEmail,
        ]) ??
        '';

    return Drawer(
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _ProfileHeaderCard(
              displayName: displayName,
              subtitle: email.isNotEmpty ? email : role,
              role: role,
              photoUrl: photoUrl,
              bannerUrl: bannerUrl,
              isLoading: _isLoadingProfile,
              onTap: _handleOpenProfile,
            ),
            const SizedBox(height: 16),
            Text(
              'Detail MikroTik & Admin',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            const _InfoTile(label: 'SSID', value: 'MT-RumahOnline-5G'),
            const _InfoTile(label: 'Gateway', value: '192.168.88.1'),
            const _InfoTile(label: 'DNS', value: '1.1.1.1 / 8.8.8.8'),
            const _InfoTile(label: 'Queue Type', value: 'pcq-download-25m'),
            const _InfoTile(label: 'Sisa Masa Aktif', value: '19 jam 21 menit'),
            const Divider(height: 24),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.settings_outlined),
              title: const Text('Pengaturan'),
              subtitle: const Text('Tema, sinkronisasi & telemetri'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: _handleOpenSettings,
            ),
            const SizedBox(height: 12),
            Text(
              'Promo Khusus Admin',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            const Card(
              elevation: 0,
              child: ListTile(
                leading: Icon(Icons.campaign_outlined),
                title: Text('Bonus 5 GB Malam Hari'),
                subtitle: Text(
                  'Berlaku 22:00–05:00 WIB untuk pelanggan terdaftar Shop Sphere.',
                ),
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () {
                Navigator.of(context).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Kontak Admin MikroTik: +62 812-0000-8888'),
                  ),
                );
              },
              icon: const Icon(Icons.support_agent),
              label: const Text('Hubungi Admin MikroTik'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileHeaderCard extends StatelessWidget {
  final String displayName;
  final String subtitle;
  final String role;
  final String? photoUrl;
  final String? bannerUrl;
  final bool isLoading;
  final VoidCallback onTap;

  const _ProfileHeaderCard({
    required this.displayName,
    required this.subtitle,
    required this.role,
    required this.photoUrl,
    required this.bannerUrl,
    required this.isLoading,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Material(
      color: colorScheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 148,
          width: double.infinity,
          child: Stack(
            fit: StackFit.expand,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [colorScheme.primary, colorScheme.tertiary],
                  ),
                ),
                child: bannerUrl != null
                    ? Image.network(
                        bannerUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const SizedBox.shrink(),
                      )
                    : null,
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.16),
                      Colors.black.withValues(alpha: 0.72),
                    ],
                  ),
                ),
              ),
              Positioned(
                top: 10,
                right: 10,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.42),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (isLoading) ...[
                        const SizedBox(
                          width: 11,
                          height: 11,
                          child: CircularProgressIndicator(
                            strokeWidth: 1.8,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 6),
                      ],
                      Text(
                        role,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: 14,
                right: 14,
                bottom: 14,
                child: Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: colorScheme.primaryContainer,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: photoUrl != null
                          ? Image.network(
                              photoUrl!,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => Icon(
                                Icons.person_rounded,
                                color: colorScheme.onPrimaryContainer,
                              ),
                            )
                          : Icon(
                              Icons.person_rounded,
                              color: colorScheme.onPrimaryContainer,
                            ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: Colors.white.withValues(alpha: 0.9),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Ketuk untuk buka profil',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: Colors.white.withValues(alpha: 0.8),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: Colors.white,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  final String label;
  final String value;

  const _InfoTile({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
