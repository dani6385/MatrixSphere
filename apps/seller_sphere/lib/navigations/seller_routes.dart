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
      path: AppRoutes.product, // '/product'
      name: 'product',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => const ProductScreen(),
    ),
    GoRoute(
      path: AppRoutes.simulation, // '/simulation'
      name: 'simulation',
      builder: (context, state) => const SimulationScreen(),
    ),
    GoRoute(
      path: AppRoutes.shopRegistration, // '/shop-registration'
      name: 'shopRegistration',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => const ShopRegistrationScreen(),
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
