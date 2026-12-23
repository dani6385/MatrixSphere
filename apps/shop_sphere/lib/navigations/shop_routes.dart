// D:/matrixsphere/apps/seller_sphere/lib/navigations/seller_routes.dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix_sphere/navigations/app_routes.dart';

import 'app_extractor.dart';

List<RouteBase> sellerRoutes({
  required GlobalKey<NavigatorState> rootNavigatorKey,
}) {
  return <RouteBase>[
    GoRoute(
      path: AppRoutes.streaming, // '/streaming'
      name: 'streaming',
      builder: (context, state) => const FollowingScreen(),
    ),
  ];
}

/// Alias kompatibilitas jika ada bagian kode lama yang masih memanggil
/// `buildFullscreenRoutes(rootNavigatorKey)`.
List<RouteBase> buildFullscreenRoutes(
  GlobalKey<NavigatorState> rootNavigatorKey,
) {
  return sellerRoutes(rootNavigatorKey: rootNavigatorKey);
}
