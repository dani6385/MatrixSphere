// matrixsphere/lib/navigations/fullscreen_routes.dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix_sphere/navigations/app_routes.dart';
import 'app_extractor.dart';
//import 'package:matrix_sphere/navigations/app_routes.dart';


List<RouteBase> sellerRoutes({
  required GlobalKey<NavigatorState> rootNavigatorKey,
}) {
  return <RouteBase>[
    /*GoRoute(
      path: AppRoutes.shopRegistration,
      name: 'stream',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => ShopRegistrationScreen(context),
    ),*/
    GoRoute(
      path: AppRoutes.product,
      name: 'stream',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) {
        final String sellerId = state.uri.queryParameters['id'] ?? '';
        return ProductScreen(sellerId: sellerId,);
      },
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
