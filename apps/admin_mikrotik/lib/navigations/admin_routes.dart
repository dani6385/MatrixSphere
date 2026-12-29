// matrixsphere/lib/navigations/fullscreen_routes.dart
import 'package:admin_mikrotik/navigations/app_extractor.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix_sphere/navigations/app_routes.dart';

List<RouteBase> adminRoutes({
  required GlobalKey<NavigatorState> rootNavigatorKey,
}) {
  return <RouteBase>[
    GoRoute(
      path: AppRoutes.home,
      name: 'Home',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => const HomeScreen(),
    ),
    GoRoute(
      path: AppRoutes.bridges,
      name: 'bridges',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => const BridgeScreen(),
    ),
    GoRoute(
      path: AppRoutes.dhcpLeases,
      name: 'dhcp-leases',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => const DhcpScreen(),
    ),
    GoRoute(
      path: AppRoutes.firewall,
      name: 'firewall',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => const FirewallScreen(),
    ),
    GoRoute(
      path: AppRoutes.hotspot,
      name: 'hotspot',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => const HotspotScreen(),
    ),
    GoRoute(
      path: AppRoutes.interfaces,
      name: 'dhcp-leases',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => const InterfaceScreen(),
    ),
    GoRoute(
      path: AppRoutes.nat,
      name: 'nat',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => const NatScreen(),
    ),
    GoRoute(
      path: AppRoutes.pppoe,
      name: 'pppoe',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => const PPPoEScreen(),
    ),
    GoRoute(
      path: AppRoutes.secrets,
      name: 'secrets',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => const SecretScreen(),
    ),
    GoRoute(
      path: AppRoutes.mikrotikConfig,
      name: 'mikrotikConfig',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => const MikrotikConfigScreen(),
    ),
  ];
}

/// Alias kompatibilitas jika ada bagian kode lama yang masih memanggil
/// `buildFullscreenRoutes(rootNavigatorKey)`.
List<RouteBase> buildFullscreenRoutes(
  GlobalKey<NavigatorState> rootNavigatorKey,
) {
  return adminRoutes(rootNavigatorKey: rootNavigatorKey);
}
