import 'package:client_connectivity/presentations/screens/home/data/home_data.dart';
import 'package:flutter/material.dart';


class HomeMainDrawer extends StatelessWidget {
  const HomeMainDrawer({
    super.key,
    required this.router,
    this.selectedRoute = '/client-connectivity',
    this.onNavigate,
  });

  final RouterDrawerProfile router;
  final String selectedRoute;
  final ValueChanged<String>? onNavigate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Drawer(
      child: Column(
        children: [
          SizedBox(
            height: 192,
            width: double.infinity,
            child: Stack(
              fit: StackFit.expand,
              children: [
                _DrawerMedia(
                  networkUrl: router.bannerUrl,
                  assetPath: router.bannerAsset,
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
                        Colors.black.withValues(alpha: 0.15),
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
                              width: 56,
                              height: 56,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white, width: 2),
                              ),
                              child: ClipOval(
                                child: _DrawerMedia(
                                  networkUrl: router.logoUrl,
                                  assetPath: router.logoAsset,
                                  fallback: Container(
                                    color: theme.colorScheme.secondaryContainer,
                                    child: const Icon(Icons.router_rounded, size: 28),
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
                                    router.hotspotName,
                                    style: theme.textTheme.titleMedium?.copyWith(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    router.routerModel,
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
                                          color: router.isOnline
                                              ? Colors.lightGreenAccent
                                              : Colors.redAccent,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        router.isOnline ? 'Router Online' : 'Router Offline',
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
                _NavTile(
                  icon: Icons.wifi_rounded,
                  label: 'Beranda Koneksi',
                  route: '/client-connectivity',
                  selectedRoute: selectedRoute,
                  onTap: onNavigate,
                ),
                _NavTile(
                  icon: Icons.confirmation_number_outlined,
                  label: 'Login Voucher',
                  route: '/client-connectivity/voucher',
                  selectedRoute: selectedRoute,
                  onTap: onNavigate,
                ),
                _NavTile(
                  icon: Icons.qr_code_scanner_rounded,
                  label: 'Scan QR Hotspot',
                  route: '/client-connectivity/scan',
                  selectedRoute: selectedRoute,
                  onTap: onNavigate,
                ),
                _NavTile(
                  icon: Icons.speed_rounded,
                  label: 'Uji Kecepatan',
                  route: '/client-connectivity/speedtest',
                  selectedRoute: selectedRoute,
                  onTap: onNavigate,
                ),
                _NavTile(
                  icon: Icons.history_rounded,
                  label: 'Riwayat Sesi',
                  route: '/client-connectivity/history',
                  selectedRoute: selectedRoute,
                  onTap: onNavigate,
                ),
                const Divider(height: 24),
                _NavTile(
                  icon: Icons.support_agent_rounded,
                  label: 'Bantuan Jaringan',
                  route: '/client-connectivity/support',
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

class _NavTile extends StatelessWidget {
  const _NavTile({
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

class _DrawerMedia extends StatelessWidget {
  const _DrawerMedia({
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
