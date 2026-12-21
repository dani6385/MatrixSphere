// D:/matrixsphere/apps/client_connectivity/lib/features/home/widgets/home_main_drawer.dart
import 'package:flutter/material.dart';

class HomeMainDrawer extends StatelessWidget {
  final String currentRoute;
  final ValueChanged<String>? onNavigate;
  final VoidCallback? onLogout;

  const HomeMainDrawer({
    super.key,
    this.currentRoute = '/home',
    this.onNavigate,
    this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Drawer(
      child: SafeArea(
        child: Column(
          children: [
            UserAccountsDrawerHeader(
              decoration: BoxDecoration(color: colorScheme.primaryContainer),
              currentAccountPicture: const CircleAvatar(
                child: Icon(Icons.router, size: 28),
              ),
              accountName: const Text(
                'Klien Shop Sphere',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              accountEmail: const Text('Hotspot ID: client-mt-088 • Aktif'),
            ),
            ListTile(
              leading: const Icon(Icons.dashboard_outlined),
              title: const Text('Beranda & Kuota'),
              selected: currentRoute == '/home',
              onTap: () => _go(context, '/home'),
            ),
            ListTile(
              leading: const Icon(Icons.local_offer_outlined),
              title: const Text('Penawaran Admin MikroTik'),
              subtitle: const Text('3 voucher tersedia'),
              onTap: () => _go(context, '/offers'),
            ),
            ListTile(
              leading: const Icon(Icons.history),
              title: const Text('Riwayat Sesi Wi-Fi'),
              subtitle: const Text('Total bulan ini: 84.2 GB'),
              onTap: () => _go(context, '/history'),
            ),
            ListTile(
              leading: const Icon(Icons.receipt_long_outlined),
              title: const Text('Tagihan & Top-Up'),
              onTap: () => _go(context, '/billing'),
            ),
            const Spacer(),
            const Divider(),
            ListTile(
              leading: Icon(Icons.logout, color: colorScheme.error),
              title: Text(
                'Keluar Sesi',
                style: TextStyle(color: colorScheme.error),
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

  void _go(BuildContext context, String route) {
    Navigator.pop(context);
    onNavigate?.call(route);
  }
}
