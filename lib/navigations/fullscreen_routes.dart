// matrixsphere/lib/navigations/fullscreen_routes.dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix_sphere/navigations/app_routes.dart';
import 'package:shared_services/shared_services.dart';
import 'app_extractor.dart';

List<RouteBase> fullScreenRoutes({
  required GlobalKey<NavigatorState> rootNavigatorKey,
  MatrixAppSource appSource = MatrixAppSource.matrixSphere,
}) {
  return <RouteBase>[
    // =========================================================================
    // 1. GRUP PROFIL & EDIT PROFIL (USER, COMPANY, SHOP)
    // =========================================================================
    GoRoute(
      path: AppRoutes.userProfile,
      name: 'userProfile',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => UserProfileScreen(appSource: appSource),
    ),
    GoRoute(
      path: AppRoutes.editUserProfile,
      name: 'editUserProfile',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => EditProfileScreen(appSource: appSource),
    ),

    GoRoute(
      path: AppRoutes.companyProfile,
      name: 'companyProfile',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) {
        final shopId =
            (state.uri.queryParameters['shopId'] ??
                    matrixSessionAuth.shopId ??
                    '')
                .trim();
        final isReadOnly =
            appSource == MatrixAppSource.shopSphere ||
            state.uri.queryParameters['readonly']?.toLowerCase() == 'true';
        return CompanyProfileScreen(
          appSource: appSource,
          shopId: shopId.isNotEmpty ? shopId : null,
          isMatrixWorker: appSource == MatrixAppSource.matrixSphere,
          canEdit: !isReadOnly,
        );
      },
    ),
    GoRoute(
      path: AppRoutes.attendanceHistory,
      name: 'Attendance History',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) {
        final shopId =
            (state.uri.queryParameters['shopId'] ??
                    matrixSessionAuth.shopId ??
                    '')
                .trim();
        final scopeParam =
            state.uri.queryParameters['scope']?.trim().toLowerCase() ?? '';
        final isSeller =
            scopeParam == 'seller' ||
            appSource == MatrixAppSource.sellerSphere;
        final attendancePath = (isSeller && shopId.isNotEmpty)
            ? 'attendance/shops/$shopId'
            : 'attendance/matrix';
        return HistoryAttendanceScreen(
          appSource: appSource,
          attendancePath: attendancePath,
        );
      },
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
      name: 'management',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => ManagementScreen(
        appSource: appSource,
        initialTargetUid: state.uri.queryParameters['uid'],
        initialShopId: state.uri.queryParameters['shopId'],
      ),
    ),
    GoRoute(
      path: AppRoutes.managementUser,
      name: 'managementUser',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) {
        final shopId =
            (state.uri.queryParameters['shopId'] ??
                    matrixSessionAuth.shopId ??
                    '')
                .trim();
        return WorkListScreen(
          appSource: appSource,
          defaultShopId:
              (appSource == MatrixAppSource.sellerSphere && shopId.isNotEmpty)
              ? shopId
              : null,
        );
      },
    ),
    GoRoute(
      path: AppRoutes.logger,
      name: 'Logger',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) {
        final shopId =
            (state.uri.queryParameters['shopId'] ??
                    matrixSessionAuth.shopId ??
                    '')
                .trim();
        final isSeller = appSource == MatrixAppSource.sellerSphere;
        return LoggerScreen(
          scope: isSeller ? LoggerScope.seller : LoggerScope.matrix,
          shopId: isSeller && shopId.isNotEmpty ? shopId : null,
        );
      },
    ),
    GoRoute(
      path: AppRoutes.wallet,
      name: 'wallet',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => WalletScreen(appSource: appSource),
    ),
    // =========================================================================
    // 3. RUTE TAMBAHAN (AKTIFKAN SAAT SCREEN SUDAH TERSEDIA)
    // =========================================================================
  ];
}

/// Alias kompatibilitas jika ada bagian kode lama yang masih memanggil
/// `buildFullscreenRoutes(rootNavigatorKey)`.
List<RouteBase> buildFullscreenRoutes(
  GlobalKey<NavigatorState> rootNavigatorKey, {
  MatrixAppSource appSource = MatrixAppSource.matrixSphere,
}) {
  return fullScreenRoutes(
    rootNavigatorKey: rootNavigatorKey,
    appSource: appSource,
  );
}
