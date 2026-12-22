import 'package:flutter/material.dart';

class SellerDrawerProfile {
  const SellerDrawerProfile({
    required this.storeName,
    required this.sellerName,
    this.bannerUrl,
    this.avatarUrl,
    this.bannerAsset,
    this.avatarAsset,
    this.isVerified = false,
  });

  final String storeName;
  final String sellerName;
  final String? bannerUrl;
  final String? avatarUrl;
  final String? bannerAsset;
  final String? avatarAsset;
  final bool isVerified;
}

class HomeMainDrawer extends StatelessWidget {
  const HomeMainDrawer({
    super.key,
    required this.seller,
    this.selectedRoute = '/client-connect',
    this.onNavigate,
    this.onSwitchToUserPanel,
  });

  final SellerDrawerProfile seller;
  final String selectedRoute;
  final ValueChanged<String>? onNavigate;
  final VoidCallback? onSwitchToUserPanel;

  @override
  Widget build(BuildContext context) {
    Theme.of(context);

    return Drawer(
      child: Column(
        children: [
          _SellerBannerHeader(seller: seller),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              children: [
                _DrawerNavItem(
                  icon: Icons.hub_outlined,
                  label: 'Client Connect Home',
                  route: '/client-connect',
                  selectedRoute: selectedRoute,
                  onTap: onNavigate,
                ),
                _DrawerNavItem(
                  icon: Icons.storefront_outlined,
                  label: 'Kelola Toko Seller',
                  route: '/seller/store',
                  selectedRoute: selectedRoute,
                  onTap: onNavigate,
                ),
                _DrawerNavItem(
                  icon: Icons.people_outline_rounded,
                  label: 'Daftar Klien',
                  route: '/client-connect/clients',
                  selectedRoute: selectedRoute,
                  onTap: onNavigate,
                ),
                _DrawerNavItem(
                  icon: Icons.analytics_outlined,
                  label: 'Laporan Koneksi',
                  route: '/client-connect/reports',
                  selectedRoute: selectedRoute,
                  onTap: onNavigate,
                ),
                const Divider(height: 24),
                ListTile(
                  leading: const Icon(Icons.person_outline_rounded),
                  title: const Text('Buka Panel User'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () {
                    Navigator.pop(context);
                    onSwitchToUserPanel?.call();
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

class _SellerBannerHeader extends StatelessWidget {
  const _SellerBannerHeader({required this.seller});

  final SellerDrawerProfile seller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SizedBox(
      height: 196,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          _MediaImage(
            networkUrl: seller.bannerUrl,
            assetPath: seller.bannerAsset,
            fallback: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    theme.colorScheme.primary,
                    theme.colorScheme.primaryContainer,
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
                  Colors.black.withValues(alpha: 0.72),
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
                          child: _MediaImage(
                            networkUrl: seller.avatarUrl,
                            assetPath: seller.avatarAsset,
                            fallback: Container(
                              color: theme.colorScheme.secondaryContainer,
                              child: const Icon(Icons.store_rounded, size: 28),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    seller.storeName,
                                    style: theme.textTheme.titleMedium?.copyWith(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                if (seller.isVerified) ...[
                                  const SizedBox(width: 4),
                                  const Icon(
                                    Icons.verified_rounded,
                                    color: Colors.lightBlueAccent,
                                    size: 18,
                                  ),
                                ],
                              ],
                            ),
                            Text(
                              seller.sellerName,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: Colors.white.withValues(alpha: 0.88),
                              ),
                              overflow: TextOverflow.ellipsis,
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

class _DrawerNavItem extends StatelessWidget {
  const _DrawerNavItem({
    required this.icon,
    required this.label,
    required this.route,
    required this.selectedRoute,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final String route;
  final String selectedRoute;
  final ValueChanged<String>? onTap;

  @override
  Widget build(BuildContext context) {
    final isSelected = route == selectedRoute;
    return ListTile(
      leading: Icon(icon),
      title: Text(label),
      selected: isSelected,
      onTap: () {
        Navigator.pop(context);
        onTap?.call(route);
      },
    );
  }
}

class _MediaImage extends StatelessWidget {
  const _MediaImage({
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
