import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';

class HomeMainDrawer extends StatelessWidget {
  final String companyName;
  final String companyTagline;
  final String? companyBannerUrl;
  final String? companyLogoUrl;
  final String currentRoute;

  const HomeMainDrawer({
    super.key,
    this.companyName = 'Rumahonline & MatrixSphere',
    this.companyTagline = 'NOC • Mikrotik & Omada Operations',
    this.companyBannerUrl,
    this.companyLogoUrl,
    this.currentRoute = '/admin-mikrotik',
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Drawer(
      child: Column(
        children: [
          // Header: Banner Company + Foto/Logo Company
          SizedBox(
            height: 195,
            width: double.infinity,
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Banner Company
                companyBannerUrl != null && companyBannerUrl!.isNotEmpty
                    ? Image.network(
                        companyBannerUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => _defaultBanner(colorScheme),
                      )
                    : _defaultBanner(colorScheme),

                // Overlay gelap agar teks terbaca
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.20),
                        Colors.black.withValues(alpha: 0.78),
                      ],
                    ),
                  ),
                ),

                // Foto/Logo Company + Identitas
                SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 54,
                              height: 54,
                              decoration: BoxDecoration(
                                color: colorScheme.surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.8),
                                  width: 2,
                                ),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child:
                                  companyLogoUrl != null &&
                                      companyLogoUrl!.isNotEmpty
                                  ? Image.network(
                                      companyLogoUrl!,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, _, _) => Icon(
                                        Icons.router_rounded,
                                        size: 28,
                                        color: colorScheme.primary,
                                      ),
                                    )
                                  : Icon(
                                      Icons.router_rounded,
                                      size: 28,
                                      color: colorScheme.primary,
                                    ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    companyName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    companyTagline,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: Colors.white.withValues(
                                        alpha: 0.85,
                                      ),
                                      fontSize: 12,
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
          ),

          // Menu Navigasi Mikrotik
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              children: [
                _DrawerNavTile(
                  icon: Icons.dashboard_outlined,
                  label: 'Dashboard Router',
                  selected: currentRoute == '/admin-mikrotik',
                  onTap: () {
                    Navigator.pop(context);
                    context.go('/admin-mikrotik');
                  },
                ),
                _DrawerNavTile(
                  icon: Icons.cable_outlined,
                  label: 'PPPoE',
                  onTap: () {
                    Navigator.pop(context);
                    AppNavigation.pushToPPPoE(context);
                  },
                ),
                _DrawerNavTile(
                  icon: Icons.vpn_key_outlined,
                  label: 'Secrets',
                  onTap: () {
                    Navigator.pop(context);
                    AppNavigation.pushToSecrets(context);
                  },
                ),
                _DrawerNavTile(
                  icon: Icons.wifi_tethering,
                  label: 'Hotspot',
                  onTap: () {
                    Navigator.pop(context);
                    AppNavigation.pushToHotspot(context);
                  },
                ),
                _DrawerNavTile(
                  icon: Icons.lan_outlined,
                  label: 'DHCP Leases',
                  onTap: () {
                    Navigator.pop(context);
                    AppNavigation.pushToDhcpLeases(context);
                  },
                ),
                _DrawerNavTile(
                  icon: Icons.settings_ethernet,
                  label: 'Interfaces',
                  onTap: () {
                    Navigator.pop(context);
                    AppNavigation.pushToInterfaces(context);
                  },
                ),
                _DrawerNavTile(
                  icon: Icons.hub_outlined,
                  label: 'Bridges',
                  onTap: () {
                    Navigator.pop(context);
                    AppNavigation.pushToBridges(context);
                  },
                ),
                _DrawerNavTile(
                  icon: Icons.security_outlined,
                  label: 'Firewall',
                  onTap: () {
                    Navigator.pop(context);
                    AppNavigation.pushToFirewall(context);
                  },
                ),
                _DrawerNavTile(
                  icon: Icons.swap_horiz,
                  label: 'NAT',
                  onTap: () {
                    Navigator.pop(context);
                    AppNavigation.pushToNat(context);
                  },
                ),
                const Divider(),
                _DrawerNavTile(
                  icon: Icons.account_tree_outlined,
                  label: 'Matrix Home',
                  onTap: () {
                    Navigator.pop(context);
                    context.go('/matrix-home');
                  },
                ),
              ],
            ),
          ),

          // Footer
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text(
              'Admin Mikrotik • MatrixSphere',
              style: TextStyle(
                fontSize: 11,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _defaultBanner(ColorScheme scheme) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [scheme.primary, scheme.primaryContainer],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
    );
  }
}

class _DrawerNavTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _DrawerNavTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.selected = false,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon),
      title: Text(label),
      selected: selected,
      onTap: onTap,
    );
  }
}
