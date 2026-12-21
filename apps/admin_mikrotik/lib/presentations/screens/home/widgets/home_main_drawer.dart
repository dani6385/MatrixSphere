// D:/matrixsphere/apps/admin_mikrotik/lib/screens/home/home_main_drawer.dart
import 'package:flutter/material.dart';
import 'package:admin_mikrotik/navigations/admin_role_guard.dart';

class HomeMainDrawer extends StatelessWidget {
  const HomeMainDrawer({
    super.key,
    required this.guardResult,
    required this.userEmail,
    required this.userUid,
    required this.currentRoute,
    required this.onNavigate,
    required this.onLogout,
  });

  final AdminGuardDecisionResult guardResult;
  final String userEmail;
  final String userUid;
  final String currentRoute;
  final void Function(String route) onNavigate;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: SafeArea(
        child: Column(
          children: [
            UserAccountsDrawerHeader(
              accountName: Text(guardResult.role ?? 'admin_mikrotik'),
              accountEmail: Text(
                '${userEmail.isEmpty ? userUid : userEmail}\n'
                'Shop: ${guardResult.shopId ?? '-'} • Sales: ${guardResult.salesAccountId ?? '-'}',
              ),
              currentAccountPicture: const CircleAvatar(
                child: Icon(Icons.admin_panel_settings_rounded),
              ),
            ),
            Expanded(
              child: ListView(
                children: [
                  _DrawerItem(
                    icon: Icons.dashboard_rounded,
                    label: 'Dashboard Home',
                    selected: currentRoute == '/home',
                    onTap: () => onNavigate('/home'),
                  ),
                  _DrawerItem(
                    icon: Icons.people_alt_rounded,
                    label: 'Pengguna Aktif',
                    selected: currentRoute == '/users',
                    onTap: () => onNavigate('/users'),
                  ),
                  _DrawerItem(
                    icon: Icons.speed_rounded,
                    label: 'Bandwidth & Simple Queue',
                    selected: currentRoute == '/queues',
                    onTap: () => onNavigate('/queues'),
                  ),
                  _DrawerItem(
                    icon: Icons.confirmation_number_rounded,
                    label: 'Upload Penjualan Voucher',
                    subtitle: guardResult.canUploadVoucherSales
                        ? 'Aktif'
                        : 'Tidak memiliki izin upload',
                    enabled: guardResult.canUploadVoucherSales,
                    selected: currentRoute == '/voucher-upload',
                    onTap: () => onNavigate('/voucher-upload'),
                  ),
                  _DrawerItem(
                    icon: Icons.article_rounded,
                    label: 'Log Mikrotik',
                    selected: currentRoute == '/logs',
                    onTap: () => onNavigate('/logs'),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.logout_rounded, color: Colors.redAccent),
              title: const Text('Keluar Sesi'),
              onTap: onLogout,
            ),
          ],
        ),
      ),
    );
  }
}

class _DrawerItem extends StatelessWidget {
  const _DrawerItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.subtitle,
    this.enabled = true,
  });

  final IconData icon;
  final String label;
  final String? subtitle;
  final bool enabled;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      enabled: enabled,
      selected: selected,
      leading: Icon(icon),
      title: Text(label),
      subtitle: subtitle == null ? null : Text(subtitle!),
      onTap: () {
        Navigator.of(context).pop();
        onTap();
      },
    );
  }
}
