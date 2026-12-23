import 'package:flutter/material.dart';
import 'package:seller_sphere/presentations/screens/home/data/home_data.dart';

class HomeMainDrawer extends StatelessWidget {
  final String activeRoute;
  final ValueChanged<String> onSelectRoute;
  final VoidCallback? onLogout;

  const HomeMainDrawer({
    super.key,
    required this.activeRoute,
    required this.onSelectRoute,
    this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Drawer(
      child: Column(
        children: [
          UserAccountsDrawerHeader(
            decoration: BoxDecoration(color: colorScheme.primaryContainer),
            currentAccountPicture: CircleAvatar(
              backgroundColor: colorScheme.primary,
              foregroundColor: colorScheme.onPrimary,
              child: const Icon(Icons.storefront_rounded, size: 28),
            ),
            accountName: Text(
              HomeData.storeName,
              style: TextStyle(
                color: colorScheme.onPrimaryContainer,
                fontWeight: FontWeight.w700,
              ),
            ),
            accountEmail: Text(
              '${HomeData.storeHandle} • ${HomeData.storeTier}',
              style: TextStyle(color: colorScheme.onPrimaryContainer),
            ),
          ),
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                _navTile(context, 'home', 'Beranda Toko', Icons.home_outlined),
                _navTile(
                  context,
                  'products',
                  'Katalog & Stok Produk',
                  Icons.inventory_2_outlined,
                ),
                _navTile(
                  context,
                  'orders',
                  'Pesanan Masuk',
                  Icons.receipt_long_outlined,
                ),
                _navTile(
                  context,
                  'finance',
                  'Keuangan & Pencairan',
                  Icons.account_balance_wallet_outlined,
                ),
                _navTile(
                  context,
                  'promotions',
                  'Voucher & Flash Sale',
                  Icons.local_offer_outlined,
                ),
                const Divider(),
                _navTile(
                  context,
                  'settings',
                  'Pengaturan Toko',
                  Icons.settings_outlined,
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.logout_rounded, color: Colors.red),
            title: const Text(
              'Keluar Akun',
              style: TextStyle(color: Colors.red, fontWeight: FontWeight.w600),
            ),
            onTap: () {
              Navigator.pop(context);
              onLogout?.call();
            },
          ),
        ],
      ),
    );
  }

  Widget _navTile(
    BuildContext context,
    String routeKey,
    String title,
    IconData icon,
  ) {
    final selected = activeRoute == routeKey;
    return ListTile(
      selected: selected,
      leading: Icon(icon),
      title: Text(title),
      onTap: () {
        Navigator.pop(context);
        onSelectRoute(routeKey);
      },
    );
  }
}
