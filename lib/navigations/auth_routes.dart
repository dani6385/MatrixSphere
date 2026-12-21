// D:/matrixsphere/lib/navigations/auth_routes.dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix_sphere/navigations/app_routes.dart';
import 'package:shared_services/shared_services.dart';

import 'app_extractor.dart';

List<RouteBase> authRoutes({
  required GlobalKey<NavigatorState> rootNavigatorKey,
  LoginPortalConfig portal = MatrixLoginPortals.matrixSphere,
  MatrixAppSource appSource = MatrixAppSource.matrixSphere,
  void Function(BuildContext context, LoginPortalConfig portal)? onLoginSuccess,
}) {
  return <RouteBase>[
    GoRoute(
      path: AppRoutes.login,
      name: 'login',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) {
        final portalParam = state.uri.queryParameters['portal'];
        final activePortal = portalParam == null
            ? portal
            : MatrixLoginPortals.fromKey(portalParam);

        return LoginScreen(
          portal: activePortal,
          appSource: appSource,
          onLoginSuccess: () {
            if (onLoginSuccess != null) {
              onLoginSuccess(context, activePortal);
            } else {
              context.go(AppRoutes.home);
            }
          },
        );
      },
    ),
    GoRoute(
      path: AppRoutes.loginOption,
      name: 'loginOption',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => const LoginOptionScreen(),
    ),
  ];
}
