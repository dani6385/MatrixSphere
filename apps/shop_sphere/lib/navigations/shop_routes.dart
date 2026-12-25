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
      path: AppRoutes.userRegistration,
      name: 'Registration',
      builder: (context, state) => const RegistrationScreen(),
    ),
    GoRoute(
      path: AppRoutes.forgotPassword,
      name: 'Forgot Password',
      builder: (context, state) => const ResetPasswordScreen(),
    ),
    GoRoute(
      path: AppRoutes.verifyEmail,
      name: 'Verification',
      builder: (context, state) => const VerificationScreen(targetContact: ''),
    ),
    // App Shell Branches
    GoRoute(
      path: AppRoutes.streaming,
      name: 'streaming',
      builder: (context, state) => const FollowingScreen(),
    ),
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
  return shopRoutes(rootNavigatorKey: rootNavigatorKey);
}
