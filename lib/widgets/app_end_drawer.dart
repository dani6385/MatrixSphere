import 'package:flutter/material.dart';
import 'package:logger/logger.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';
import 'package:shared_ui/shared_ui.dart';

final Logger logger = Logger();

class AppEndDrawer {
  final String title;
  final IconData icon;
  final String label;
  final String route;
  final VoidCallback? onTap;

  const AppEndDrawer({
    required this.title,
    required this.icon,
    required this.label,
    required this.route,
    this.onTap,
  });
}

void _closeEndDrawerIfOpen(BuildContext itemContext) {
  final scaffoldState = Scaffold.maybeOf(itemContext);
  if (scaffoldState != null && scaffoldState.isEndDrawerOpen) {
    scaffoldState.closeEndDrawer();
    return;
  }

  final navigator = Navigator.of(itemContext);
  if (navigator.canPop()) {
    navigator.pop();
  }
}

List<AppEndDrawer> getEndDrawerItems(
  BuildContext hostContext, {
  required String currentRoute,
  VoidCallback? onRefreshChildData,
  VoidCallback? onLogoutSuccess,
}) {
  return [
    if (onRefreshChildData != null)
      AppEndDrawer(
        title: 'Setting',
        icon: Icons.settings,
        label: 'Pengaturan Aplikasi',
        route: currentRoute,
        onTap: () {
          logger.i('Pengaturan Aplikasi tapped from $currentRoute');
          _closeEndDrawerIfOpen(hostContext);

          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!hostContext.mounted) return;
            AppNavigation.openSettings(hostContext);
            onRefreshChildData();
          });
        },
      ),
    AppEndDrawer(
      title: 'Logout',
      icon: Icons.logout,
      label: 'Keluar dari sesi akun aktif pada aplikasi.',
      route: currentRoute,
      onTap: () {
        _closeEndDrawerIfOpen(hostContext);

        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!hostContext.mounted) return;
          if (onLogoutSuccess != null) {
            onLogoutSuccess();
          } else {
            LogoutCard.showConfirmation(hostContext);
          }
        });
      },
    ),
  ];
}

List<SideMenuItem> getEndDrawerSideMenuItems(
  BuildContext hostContext, {
  required String currentRoute,
  VoidCallback? onRefreshChildData,
  VoidCallback? onLogoutSuccess,
}) {
  final drawerItems = getEndDrawerItems(
    hostContext,
    currentRoute: currentRoute,
    onRefreshChildData: onRefreshChildData,
    onLogoutSuccess: onLogoutSuccess,
  );

  return drawerItems.map((item) {
    return SideMenuItem(
      title: item.title,
      icon: item.icon,
      label: item.label,
      route: item.route,
      isSelected: false,
      onTap: item.onTap ?? () {},
    );
  }).toList();
}