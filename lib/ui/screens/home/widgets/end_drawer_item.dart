// lib/navigations/widgets/app_end_drawer_items.dart

//import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:logger/logger.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';
//import 'package:matrix_sphere/navigations/app_navigation.dart';
import 'package:shared_ui/shared_ui.dart';

final Logger logger = Logger();

class MenuDrawer {
  final String title;
  final IconData icon;
  final String label;
  final String route;
  final VoidCallback? onTap;

  MenuDrawer({
    required this.title,
    required this.icon,
    required this.label,
    required this.route,
    this.onTap,
  });
}

List<MenuDrawer> getEndDrawerItems(
  BuildContext context, {
  required String currentRoute,
  VoidCallback? onRefreshChildData,
  VoidCallback? onLogoutSuccess,
}) {
  final BuildContext screenContext = context;
  return [
    if (onRefreshChildData != null)
      MenuDrawer(
        title: 'Setting',
        icon: Icons.settings,
        label: 'Pengaturan Aplikasi',
        route: '',
        onTap: () async {
          logger.i('Kelola Jabatan Pekerja tapped');
          // 1. Tutup EndDrawer terlebih dahulu
          if (Navigator.of(screenContext).canPop()) {
            Navigator.of(screenContext).pop();
          }

          // 2. Pastikan context masih mounted, lalu buka Settings
          if (!screenContext.mounted) return;
          AppNavigation.openSettings(screenContext);
          onRefreshChildData();
        },
      ),
    MenuDrawer(
      title: 'Logout',
      icon: Icons.logout,
      label: 'Keluar dari sesi akun aktif pada aplikasi.',
      route: '',
      onTap: () {
        // Tutup EndDrawer terlebih dahulu sebelum memunculkan dialog
        if (Navigator.of(screenContext).canPop()) {
          Navigator.of(screenContext).pop();
        }
        if (!screenContext.mounted) return;
        LogoutCard.showConfirmation(screenContext);
      },
    ),
  ];
}

List<SideMenuItem> getEndDrawerSideMenuItems(
  BuildContext context, {
  required String currentRoute,
  VoidCallback? onRefreshChildData,
  VoidCallback? onLogoutSuccess,
}) {
  final drawerItems = getEndDrawerItems(
    context,
    currentRoute: currentRoute,
    onRefreshChildData: onRefreshChildData,
    onLogoutSuccess: onLogoutSuccess,
  );

  return drawerItems.map((item) {
    return SideMenuItem(
      title: item.title,
      icon: item.icon,
      label: item.label,
      route: '',
      isSelected: false,
      onTap: item.onTap ?? () {},
    );
  }).toList();
}
