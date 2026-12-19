import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix_sphere/navigations/app_routes.dart';
import 'app_extractor.dart';

List<RouteBase> authRoutes({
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
    // Halaman pilihan metode masuk (opsional)
    GoRoute(
      path: AppRoutes.loginOption,
      name: 'loginOption',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => const LoginOptionScreen(),
    ),
  ];
}
