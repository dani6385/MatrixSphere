// D:/matrixsphere/apps/shop_sphere/lib/navigations/shop_routes.dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix_sphere/navigations/app_routes.dart';

import 'app_extractor.dart';

List<RouteBase> shopRoutes({
  required GlobalKey<NavigatorState> rootNavigatorKey,
}) {
  return <RouteBase>[
    // Auth Routes
    GoRoute(
      path: AppRoutes.userRegistration, // '/streaming'
      name: 'Registration',
      builder: (context, state) => const RegistrationScreen(),
    ),
    GoRoute(
      path: AppRoutes.forgotPassword, // '/streaming'
      name: 'Forgot Password',
      builder: (context, state) => const ResetPasswordScreen(),
    ),
    GoRoute(
      path: AppRoutes.verifyEmail, // '/streaming'
      name: 'Verification',
      builder: (context, state) => const VerificationScreen(targetContact: ''),
    ),
    // App Shell Branches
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
  return shopRoutes(rootNavigatorKey: rootNavigatorKey);
}
