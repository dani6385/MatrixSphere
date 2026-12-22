import 'package:flutter/material.dart';

class UserDrawerProfile {
  const UserDrawerProfile({
    required this.fullName,
    required this.email,
    this.roleLabel = 'User',
    this.bannerUrl,
    this.avatarUrl,
    this.bannerAsset,
    this.avatarAsset,
  });

  final String fullName;
  final String email;
  final String roleLabel;
  final String? bannerUrl;
  final String? avatarUrl;
  final String? bannerAsset;
  final String? avatarAsset;
}

class HomeEndDrawer extends StatelessWidget {
  const HomeEndDrawer({
    super.key,
    required this.user,
    this.onProfileTap,
    this.onSettingsTap,
    this.onLogoutTap,
  });

  final UserDrawerProfile user;
  final VoidCallback? onProfileTap;
  final VoidCallback? onSettingsTap;
  final VoidCallback? onLogoutTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Drawer(
      child: Column(
        children: [
          _UserBannerHeader(user: user),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              children: [
                ListTile(
                  leading: const Icon(Icons.badge_outlined),
                  title: const Text('Profil Saya'),
                  onTap: () {
                    Navigator.pop(context);
                    onProfileTap?.call();
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.settings_outlined),
                  title: const Text('Pengaturan Akun'),
                  onTap: () {
                    Navigator.pop(context);
                    onSettingsTap?.call();
                  },
                ),
                const Divider(height: 24),
                ListTile(
                  leading: Icon(Icons.logout_rounded, color: theme.colorScheme.error),
                  title: Text(
                    'Keluar',
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    onLogoutTap?.call();
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _UserBannerHeader extends StatelessWidget {
  const _UserBannerHeader({required this.user});

  final UserDrawerProfile user;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SizedBox(
      height: 196,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          _UserMediaImage(
            networkUrl: user.bannerUrl,
            assetPath: user.bannerAsset,
            fallback: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    theme.colorScheme.tertiary,
                    theme.colorScheme.secondaryContainer,
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.black.withValues(alpha: 0.18),
                  Colors.black.withValues(alpha: 0.74),
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 58,
                        height: 58,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                        child: ClipOval(
                          child: _UserMediaImage(
                            networkUrl: user.avatarUrl,
                            assetPath: user.avatarAsset,
                            fallback: Container(
                              color: theme.colorScheme.primaryContainer,
                              child: const Icon(Icons.person_rounded, size: 28),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user.fullName,
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              user.email,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: Colors.white.withValues(alpha: 0.88),
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                user.roleLabel,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _UserMediaImage extends StatelessWidget {
  const _UserMediaImage({
    this.networkUrl,
    this.assetPath,
    required this.fallback,
  });

  final String? networkUrl;
  final String? assetPath;
  final Widget fallback;

  @override
  Widget build(BuildContext context) {
    if (networkUrl != null && networkUrl!.trim().isNotEmpty) {
      return Image.network(
        networkUrl!,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _assetOrFallback(),
      );
    }
    return _assetOrFallback();
  }

  Widget _assetOrFallback() {
    if (assetPath != null && assetPath!.trim().isNotEmpty) {
      return Image.asset(
        assetPath!,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => fallback,
      );
    }
    return fallback;
  }
}
