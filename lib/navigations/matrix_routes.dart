// matrixsphere/lib/navigations/fullscreen_routes.dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

List<RouteBase> matrixROutes({
  required GlobalKey<NavigatorState> rootNavigatorKey,
}) {
  return <RouteBase>[
  ];
}

/// Alias kompatibilitas jika ada bagian kode lama yang masih memanggil
/// `buildFullscreenRoutes(rootNavigatorKey)`.
List<RouteBase> buildFullscreenRoutes(
  GlobalKey<NavigatorState> rootNavigatorKey,
) {
  return matrixROutes(rootNavigatorKey: rootNavigatorKey);
}
