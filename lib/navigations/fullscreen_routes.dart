// matrixsphere/lib/navigations/fullscreen_routes.dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix_sphere/navigations/app_routes.dart';
import 'package:matrix_sphere/presentations/features/settings/setting_screen.dart';
import 'app_extractor.dart';


List<RouteBase> fullScreenRoutes({
  required GlobalKey<NavigatorState> rootNavigatorKey,
}) {
  return <RouteBase>[
    
    // =========================================================================
    // 1. GRUP PROFIL & EDIT PROFIL (USER, COMPANY, SHOP)
    // =========================================================================
    GoRoute(
      path: AppRoutes.userProfile,
      name: 'userProfile',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => UserProfileScreen(),
    ),
    GoRoute(
      path: AppRoutes.companyProfile,
      name: 'companyProfile',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) =>
          CompanyProfileScreen(),
    ),
    GoRoute(
      path: AppRoutes.attendanceHistory,
      name: 'Attendance History',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => const HistoryAttendanceScreen(),
    ),
    // =========================================================================
    // 2. PENGATURAN & FITUR OPERASIONAL LAYAR PENUH
    // =========================================================================
    GoRoute(
      path: AppRoutes.messages,
      name: 'Messages',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => const MessangerScreen(),
    ),
    GoRoute(
      path: AppRoutes.notifications,
      name: 'Notifications',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => const NotificationScreen(),
    ),
    GoRoute(
      path: AppRoutes.settings,
      name: 'Setting',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => const SettingScreen(),
    ),
    GoRoute(
      path: AppRoutes.userManagement,
      name: 'Pusat BAntusa',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => const WorkListScreen(),
    ),
    // =========================================================================
    // 3. RUTE TAMBAHAN (AKTIFKAN SAAT SCREEN SUDAH TERSEDIA)
    // =========================================================================
  ];
}

/// Alias kompatibilitas jika ada bagian kode lama yang masih memanggil
/// `buildFullscreenRoutes(rootNavigatorKey)`.
List<RouteBase> buildFullscreenRoutes(
  GlobalKey<NavigatorState> rootNavigatorKey,
) {
  return fullScreenRoutes(rootNavigatorKey: rootNavigatorKey);
}
