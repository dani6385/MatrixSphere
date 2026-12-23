import 'package:flutter/material.dart';

class SystemMainDrawer extends StatelessWidget {
  final String systemName;
  final String systemVersion;
  final String bannerUrl;
  final String systemPhotoUrl;
  final VoidCallback? onNavigateHome;
  final VoidCallback? onNavigateMonitor;
  final VoidCallback? onNavigateTransaction;
  final VoidCallback? onNavigateFinancial;
  final VoidCallback? onNavigateStreaming;
  final VoidCallback? onNavigateSimulation;

  const SystemMainDrawer({
    super.key,
    this.systemName = 'Core System Engine',
    this.systemVersion = 'Matrix Sphere • Moderasi Seller',
    this.bannerUrl =
        'https://images.unsplash.com/photo-1518770660439-4636190af475?w=1200',
    this.systemPhotoUrl =
        'https://images.unsplash.com/photo-1558494949-ef010cbdcc31?w=400',
    this.onNavigateHome,
    this.onNavigateMonitor,
    this.onNavigateTransaction,
    this.onNavigateFinancial,
    this.onNavigateStreaming,
    this.onNavigateSimulation,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          SizedBox(
            height: 210,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.network(
                  bannerUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(color: scheme.primary),
                ),
                Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Colors.black26, Colors.black87],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 40, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      CircleAvatar(
                        radius: 32,
                        backgroundColor: Colors.white,
                        child: ClipOval(
                          child: Image.network(
                            systemPhotoUrl,
                            width: 60,
                            height: 60,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) =>
                                const Icon(Icons.memory, size: 32),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        systemName,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        systemVersion,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          ListTile(
            leading: const Icon(Icons.shield_outlined),
            title: const Text('Pelacakan Seller (Aktif)'),
            selected: true,
            onTap: () => Navigator.pop(context),
          ),
          if (onNavigateHome != null)
            ListTile(
              leading: const Icon(Icons.home_outlined),
              title: const Text('Home'),
              onTap: () {
                Navigator.pop(context);
                onNavigateHome!();
              },
            ),
          if (onNavigateMonitor != null)
            ListTile(
              leading: const Icon(Icons.monitor_heart_outlined),
              title: const Text('Matrix Monitor'),
              onTap: () {
                Navigator.pop(context);
                onNavigateMonitor!();
              },
            ),
          if (onNavigateTransaction != null)
            ListTile(
              leading: const Icon(Icons.receipt_long_outlined),
              title: const Text('Transaction Log'),
              onTap: () {
                Navigator.pop(context);
                onNavigateTransaction!();
              },
            ),
          if (onNavigateFinancial != null)
            ListTile(
              leading: const Icon(Icons.account_balance_wallet_outlined),
              title: const Text('Financial Management'),
              onTap: () {
                Navigator.pop(context);
                onNavigateFinancial!();
              },
            ),
          if (onNavigateStreaming != null)
            ListTile(
              leading: const Icon(Icons.live_tv_outlined),
              title: const Text('CCTV & Live Streaming'),
              onTap: () {
                Navigator.pop(context);
                onNavigateStreaming!();
              },
            ),
          if (onNavigateSimulation != null)
            ListTile(
              leading: const Icon(Icons.calculate_outlined),
              title: const Text('Production Simulation'),
              onTap: () {
                Navigator.pop(context);
                onNavigateSimulation!();
              },
            ),
        ],
      ),
    );
  }
}
