import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix_sphere/navigations/app_routes.dart';

class LiveMainDrawer extends StatelessWidget {
  const LiveMainDrawer({
    super.key,
    required this.liveCount,
    required this.totalStreams,
    required this.onRefresh,
  });

  final int liveCount;
  final int totalStreams;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Drawer(
      child: Column(
        children: [
          DrawerHeader(
            margin: EdgeInsets.zero,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [colorScheme.primary, colorScheme.primaryContainer],
              ),
            ),
            child: Align(
              alignment: Alignment.bottomLeft,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.live_tv_rounded,
                    color: Colors.white,
                    size: 32,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Live Seller',
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    '$liveCount live • $totalStreams channel terdaftar',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: Colors.white.withValues(alpha: 0.9),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              children: [
                ListTile(
                  leading: const Icon(Icons.home_rounded),
                  title: const Text('Home'),
                  onTap: () {
                    Navigator.of(context).pop();
                    context.go(AppRoutes.home);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.dynamic_feed_rounded),
                  title: const Text('Feed / Follow'),
                  onTap: () {
                    Navigator.of(context).pop();
                    context.go(AppRoutes.followStore);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.explore_rounded),
                  title: const Text('Jelajah Produk'),
                  onTap: () {
                    Navigator.of(context).pop();
                    context.push(AppRoutes.explore);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.shopping_cart_rounded),
                  title: const Text('Keranjang'),
                  onTap: () {
                    Navigator.of(context).pop();
                    context.go(AppRoutes.cart);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.receipt_long_rounded),
                  title: const Text('Pesanan'),
                  onTap: () {
                    Navigator.of(context).pop();
                    context.go(AppRoutes.orders);
                  },
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.person_rounded),
                  title: const Text('Akun Saya'),
                  onTap: () {
                    Navigator.of(context).pop();
                    context.push(AppRoutes.account);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.refresh_rounded),
                  title: const Text('Muat Ulang Siaran'),
                  onTap: () {
                    Navigator.of(context).pop();
                    onRefresh();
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
