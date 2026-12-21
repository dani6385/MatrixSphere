// matrixsphere/lib/navigations/fullscreen_routes.dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

List<RouteBase> clientRoutes({
  required GlobalKey<NavigatorState> rootNavigatorKey,
}) {
  return <RouteBase>[
    /*GoRoute(
      path: AppRoutes.companyProfile,
      name: 'companyProfile',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => HomeScreen(),
    ),*/
  ];
}

/// Alias kompatibilitas jika ada bagian kode lama yang masih memanggil
/// `buildFullscreenRoutes(rootNavigatorKey)`.
List<RouteBase> buildFullscreenRoutes(
  GlobalKey<NavigatorState> rootNavigatorKey,
) {
  return clientRoutes(rootNavigatorKey: rootNavigatorKey);
}
