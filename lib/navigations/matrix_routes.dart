// matrixsphere/lib/navigations/fullscreen_routes.dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix_sphere/navigations/app_extractor.dart';

import 'app_routes.dart';

List<RouteBase> matrixROutes({
  required GlobalKey<NavigatorState> rootNavigatorKey,
}) {
  return <RouteBase>[
    // Halaman masuk utama skip login screen dan langsuk ke home,
    GoRoute(
      path: AppRoutes.login,
      name: 'login',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => const LoginScreen(),
    ),
    // =========================================================================
    // 1. GRUP PROFIL & EDIT PROFIL (USER, COMPANY, SHOP)
    // =========================================================================
    GoRoute(
      path: AppRoutes.userProfile,
      name: 'userProfile',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => UserProfileScreen(),
    ),
  ];
}

/// Alias kompatibilitas jika ada bagian kode lama yang masih memanggil
/// `buildFullscreenRoutes(rootNavigatorKey)`.
List<RouteBase> buildFullscreenRoutes(
  GlobalKey<NavigatorState> rootNavigatorKey,
) {
  return matrixROutes(rootNavigatorKey: rootNavigatorKey);
}
