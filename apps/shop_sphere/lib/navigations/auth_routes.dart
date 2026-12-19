// matrixsphere/apps/lib/navigations/auth_routes.dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix_sphere/navigations/app_routes.dart';
import 'app_extractor.dart';
//import 'package:matrix_sphere/navigations/app_navigation.dart';

List<RouteBase> authRoutes({
  required GlobalKey<NavigatorState> rootNavigatorKey,
}) {
  return <RouteBase>[
    // Halaman masuk utama
    GoRoute(
      path: AppRoutes.loginId,
      name: 'login',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => ShopUserLoginScreen(),
    ),/*
    // Halaman pilihan metode masuk (opsional)
    GoRoute(
      path: AppRoutes.loginOption,
      name: 'loginOption',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => const LoginOptionScreen(),
    ),*/
    // Halaman pendaftaran pengguna baru
    GoRoute(
      path: AppRoutes.userRegistration,
      name: 'userRegistration',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => const ShopUserRegistrationScreen(),
    ),
  
    GoRoute(
      path: AppRoutes.forgotPassword,
      name: 'forgotPassword',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => const ResetPasswordScreen(),
    ),
    // Halaman verifikasi email
    GoRoute(
      path: AppRoutes.verifyEmail,
      name: 'verifyEmail',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => const VerificationScreen(targetContact: '',),
    ),
  ];
}
