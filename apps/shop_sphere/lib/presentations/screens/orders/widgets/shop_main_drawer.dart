// D:\matrixsphere\apps\shop_sphere\lib\presentations\screens\orders\widgets\order_main_drawer.dart
import 'package:flutter/material.dart';

class OrderMainDrawer extends StatelessWidget {
  final String? userName;
  final String? userEmail;
  final String? shopUid;
  final String? shopId;
  final VoidCallback? onGoHome;
  final VoidCallback? onGoCart;
  final VoidCallback? onGoUserProfile;
  final VoidCallback? onLogout;

  const OrderMainDrawer({
    super.key,
    this.userName,
    this.userEmail,
    this.shopUid,
    this.shopId,
    this.onGoHome,
    this.onGoCart,
    this.onGoUserProfile,
    this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final displayName = (userName != null && userName!.trim().isNotEmpty)
        ? userName!.trim()
        : 'Pengguna Shop Sphere';

    return Drawer(
      child: SafeArea(
        child: Column(
          children: [
            UserAccountsDrawerHeader(
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer,
              ),
              currentAccountPicture: CircleAvatar(
                backgroundColor: theme.colorScheme.primary,
                foregroundColor: theme.colorScheme.onPrimary,
                child: Text(
                  displayName[0].toUpperCase(),
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              accountName: Text(
                displayName,
                style: TextStyle(
                  color: theme.colorScheme.onPrimaryContainer,
                  fontWeight: FontWeight.bold,
                ),
              ),
              accountEmail: Text(
                userEmail ?? (shopUid != null ? 'UID: $shopUid' : 'Belum Login'),
                style: TextStyle(color: theme.colorScheme.onPrimaryContainer),
              ),
            ),
            if (shopId != null && shopId!.trim().isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Chip(
                    avatar: const Icon(Icons.store_outlined, size: 16),
                    label: Text('Shop ID: ${shopId!.trim()}'),
                  ),
                ),
              ),
            ListTile(
              leading: const Icon(Icons.home_outlined),
              title: const Text('Beranda Katalog'),
              onTap: () {
                Navigator.pop(context);
                onGoHome?.call();
              },
            ),
            ListTile(
              leading: const Icon(Icons.shopping_cart_outlined),
              title: const Text('Keranjang Saya'),
              onTap: () {
                Navigator.pop(context);
                onGoCart?.call();
              },
            ),
            ListTile(
              leading: const Icon(Icons.person_outline),
              title: const Text('Akun Saya'),
              onTap: () {
                Navigator.pop(context);
                onGoUserProfile?.call();
              },
            ),
            const Spacer(),
            const Divider(height: 1),
            if (onLogout != null)
              ListTile(
                leading: const Icon(Icons.logout, color: Colors.red),
                title: const Text(
                  'Keluar dari Sesi',
                  style: TextStyle(color: Colors.red),
                ),
                onTap: () {
                  Navigator.pop(context);
                  onLogout?.call();
                },
              ),
          ],
        ),
      ),
    );
  }
}
