// matrixsphere/lib/navigations/fullscreen_routes.dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix_sphere/navigations/app_extractor.dart';

import 'app_routes.dart';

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
      builder: (context, state) => CompanyProfileScreen(),
    ),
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
    GoRoute(
      path: AppRoutes.settings,
      name: 'Setting',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => const SettingScreen(),
    ),
    GoRoute(
      path: AppRoutes.management,
      name: 'Pusat BAntusa',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => const ManagementScreen(),
    ),
    // =========================================================================
    // 3. RUTE TAMBAHAN (AKTIFKAN SAAT SCREEN SUDAH TERSEDIA)
    // =========================================================================
    GoRoute(
      path: AppRoutes.attendanceHistory, // '/attendance-history'
      name: 'attendance-history',
      builder: (context, state) => const AttendanceHistoryScreen(),
    ),
    GoRoute(
      path: AppRoutes.attendanceCalendar, // '/attendance-calendar'
      name: 'attendance-calendar',
      builder: (context, state) {
        final workerId = state.extra is String ? state.extra as String : null;
        return AttendanceCalendarScreen(workerId: workerId);
      },
    ),
  ];
}

/// Alias kompatibilitas jika ada bagian kode lama yang masih memanggil
/// `buildFullscreenRoutes(rootNavigatorKey)`.
List<RouteBase> buildFullscreenRoutes(
  GlobalKey<NavigatorState> rootNavigatorKey,
) {
  return fullScreenRoutes(rootNavigatorKey: rootNavigatorKey);
}
