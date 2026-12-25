// matrixsphere/lib/navigations/fullscreen_routes.dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix_sphere/navigations/app_extractor.dart';
import 'package:matrix_sphere/navigations/app_routes.dart';
import 'app_extractor.dart';

List<RouteBase> shopRoutes({
  required GlobalKey<NavigatorState> rootNavigatorKey,
}) {
  return <RouteBase>[
    GoRoute(
      path: AppRoutes.userRegistration,
      name: 'User Registration',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => RegistrationScreen(),
    ),
    GoRoute(
      path: AppRoutes.forgotPassword,
      name: 'Pencarian',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => ResetPasswordScreen(),
    ),
    GoRoute(
      path: AppRoutes.verifyEmail,
      name: 'Pencarian',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => VerificationScreen(targetContact: '',),
    ),
    // =========================================================================
    // 1. GRUP PROFIL & EDIT PROFIL (USER, COMPANY, SHOP)
    // =========================================================================
    GoRoute(
      path: AppRoutes.searching,
      name: 'Pencarian',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => SearchingScreen(initialQuery: '',),
    ),
    GoRoute(
      path: AppRoutes.userProfile,
      name: 'userProfile',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => const UserProfileScreen(),
    ),
    /*GoRoute(
      path: AppRoutes.editUserProfile,
      name: 'editProfile',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => const EditUserProfileScreen(),
    ),*/

    // =========================================================================
    // 2. PENGATURAN & FITUR OPERASIONAL LAYAR PENUH
    // =========================================================================
    GoRoute(
      path: AppRoutes.chats,
      name: 'Messages',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => const ChatScreen(),
    ),
    GoRoute(
      path: AppRoutes.notifications,
      name: 'Notifications',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => const NotificationScreen(),
    ),
    /*GoRoute(
      path: AppRoutes.settings,
      name: 'Setting',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => const SettingsScreen(),
    ),
    GoRoute(
      path: AppRoutes.helpCenter,
      name: 'Pusat BAntusa',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => const HelpCenterScreen(),
    ),
    // =========================================================================
    // 3. RUTE TAMBAHAN (AKTIFKAN SAAT SCREEN SUDAH TERSEDIA)
    // =========================================================================
    
    GoRoute(
      path: AppRoutes.scanQr,
      name: 'scanQr',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => const ScannerScreen(),
    ),
    GoRoute(
      path: AppRoutes.simulation,
      name: 'simulation',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => const SimulationScreen(),
    ),
    GoRoute(
      path: AppRoutes.stream,
      name: 'stream',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) {
        final String streamId = state.uri.queryParameters['id'] ?? '';
        return StreamingScreen(streamId: streamId);
      },
    ),
    */
  ];
}

/// Alias kompatibilitas jika ada bagian kode lama yang masih memanggil
/// `buildFullscreenRoutes(rootNavigatorKey)`.
List<RouteBase> buildFullscreenRoutes(
  GlobalKey<NavigatorState> rootNavigatorKey,
) {
  return shopRoutes(rootNavigatorKey: rootNavigatorKey);
}
