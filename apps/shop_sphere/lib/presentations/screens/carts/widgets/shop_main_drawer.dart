// D:\matrixsphere\apps\shop_sphere\lib\presentations\screens\cart\widgets\shop_cart_main_drawer.dart
import 'package:flutter/material.dart';

class ShopCartMainDrawer extends StatelessWidget {
  final String? userName;
  final String? userEmail;
  final String? shopUid;
  final String? shopId;
  final VoidCallback? onGoHome;
  final VoidCallback? onGoOrders;
  final VoidCallback? onGoAccount;
  final VoidCallback? onLogout;

  const ShopCartMainDrawer({
    super.key,
    this.userName,
    this.userEmail,
    this.shopUid,
    this.shopId,
    this.onGoHome,
    this.onGoOrders,
    this.onGoAccount,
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
              leading: const Icon(Icons.receipt_long_outlined),
              title: const Text('Riwayat Pesanan'),
              onTap: () {
                Navigator.pop(context);
                onGoOrders?.call();
              },
            ),
            ListTile(
              leading: const Icon(Icons.person_outline),
              title: const Text('Akun Saya'),
              onTap: () {
                Navigator.pop(context);
                onGoAccount?.call();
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
