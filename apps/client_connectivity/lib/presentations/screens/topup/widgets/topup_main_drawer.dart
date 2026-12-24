import 'package:client_connectivity/presentations/screens/topup/data/topup_data.dart';
import 'package:flutter/material.dart';

class TopupMainDrawer extends StatelessWidget {
  const TopupMainDrawer({
    super.key,
    required this.seller,
    this.selectedRoute = '/client-connect/topup',
    this.onNavigate,
  });

  final TopupSellerDrawer seller;
  final String selectedRoute;
  final ValueChanged<String>? onNavigate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Drawer(
      child: Column(
        children: [
          SizedBox(
            height: 196,
            width: double.infinity,
            child: Stack(
              fit: StackFit.expand,
              children: [
                _MediaSlot(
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
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Container(
                          width: 58,
                          height: 58,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                          child: ClipOval(
                            child: _MediaSlot(
                              networkUrl: seller.photoUrl,
                              assetPath: seller.photoAsset,
                              fallback: Container(
                                color: theme.colorScheme.secondaryContainer,
                                child: const Icon(Icons.storefront_rounded, size: 28),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                seller.storeName,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                seller.subtitle,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: Colors.white.withValues(alpha: 0.88),
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: seller.isOnline
                                          ? Colors.lightGreenAccent
                                          : Colors.redAccent,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    seller.isOnline ? 'Seller Aktif' : 'Offline',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: Colors.white,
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
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              children: [
                _DrawerTile(
                  icon: Icons.hub_outlined,
                  label: 'Client Connect Home',
                  route: '/client-connect',
                  selectedRoute: selectedRoute,
                  onTap: onNavigate,
                ),
                _DrawerTile(
                  icon: Icons.account_balance_wallet_outlined,
                  label: 'Topup Saldo & Paket',
                  route: '/client-connect/topup',
                  selectedRoute: selectedRoute,
                  onTap: onNavigate,
                ),
                _DrawerTile(
                  icon: Icons.receipt_long_outlined,
                  label: 'Riwayat Transaksi',
                  route: '/client-connect/topup-history',
                  selectedRoute: selectedRoute,
                  onTap: onNavigate,
                ),
                _DrawerTile(
                  icon: Icons.router_outlined,
                  label: 'Status MikroTik',
                  route: '/client-connect/mikrotik',
                  selectedRoute: selectedRoute,
                  onTap: onNavigate,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DrawerTile extends StatelessWidget {
  const _DrawerTile({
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
    return ListTile(
      leading: Icon(icon),
      title: Text(label),
      selected: route == selectedRoute,
      onTap: () {
        Navigator.pop(context);
        onTap?.call(route);
      },
    );
  }
}

class _MediaSlot extends StatelessWidget {
  const _MediaSlot({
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
