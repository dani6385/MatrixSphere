// D:/matrixsphere/apps/client_connectivity/lib/navigations/client_routes.dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

List<RouteBase> clientRoutes({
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
  return clientRoutes(rootNavigatorKey: rootNavigatorKey);
}
