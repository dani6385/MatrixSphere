import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'app_extractor.dart';
import 'app_routes.dart';

List<RouteBase> authRoutes({
  required GlobalKey<NavigatorState> rootNavigatorKey,
}) {
  return <RouteBase>[
    // Halaman pilihan metode masuk (opsional)
    /*GoRoute(
      path: AppRoutes.loginOptions,
      name: 'loginOptions',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => LoginOptionScreen(
        onSuccess: () {
          // Sambungkan ke notifier sesi lokal di app_router.dart jika dipakai:
          // localLoginSessionNotifier.value = true;
          context.go(AppRoutes.home);
        },
      ),
    ),*/
    // Halaman masuk utama skip login screen dan langsuk ke home,
    GoRoute(
      path: AppRoutes.login,
      name: 'login',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => const LoginScreen(),
    ),
  ];
}
