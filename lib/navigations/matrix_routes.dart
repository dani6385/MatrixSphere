// matrixsphere/lib/navigations/fullscreen_routes.dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';


import 'app_extractor.dart';
import 'app_routes.dart';

List<RouteBase> matrixROutes({
  required GlobalKey<NavigatorState> rootNavigatorKey,
}) {
  return <RouteBase>[
    GoRoute(
      path: AppRoutes.home,
      name: 'Home',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => const HomeScreen(),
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
