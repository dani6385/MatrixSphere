// D:/matrixsphere/lib/navigations/auth_routes.dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix_sphere/navigations/app_routes.dart';
import 'package:shared_services/shared_services.dart';

import 'app_extractor.dart';

LoginPortalConfig? resolveAuthPortal({
  LoginPortalConfig? explicitPortal,
  String? rawPortalKey,
  LoginPortalConfig fallbackPortal = MatrixLoginPortals.matrixSphere,
}) {
  if (explicitPortal != null) return explicitPortal;
  if (MatrixLoginPortals.isLocked) {
    return MatrixLoginPortals.lockedPortal!;
  }
  if (rawPortalKey != null && rawPortalKey.trim().isNotEmpty) {
    return MatrixLoginPortals.fromKey(rawPortalKey);
  }
  return fallbackPortal;
}

LoginPortalConfig? _resolveRoutePortal(
  GoRouterState state, {
  LoginPortalConfig fallbackPortal = MatrixLoginPortals.matrixSphere,
}) {
  final extra = state.extra;
  LoginPortalConfig? explicitPortal;
  String? rawKey = state.uri.queryParameters['portal'];

  if (extra is LoginPortalConfig) {
    explicitPortal = extra;
  } else if (extra is Map) {
    if (extra['portal'] is LoginPortalConfig) {
      explicitPortal = extra['portal'] as LoginPortalConfig;
    }
    rawKey ??= extra['portalKey']?.toString();
  } else if (extra is String && extra.trim().isNotEmpty) {
    rawKey ??= extra;
  }

  return resolveAuthPortal(
    explicitPortal: explicitPortal,
    rawPortalKey: rawKey,
    fallbackPortal: fallbackPortal,
  );
}

List<RouteBase> authRoutes({
  required GlobalKey<NavigatorState> rootNavigatorKey,
  LoginPortalConfig portal = MatrixLoginPortals.matrixSphere,
  MatrixAppSource appSource = MatrixAppSource.matrixSphere,
  bool? lockPortalSelection,
  void Function(BuildContext context, LoginPortalConfig portal)? onLoginSuccess,
}) {
  final effectiveLock = lockPortalSelection ?? MatrixLoginPortals.isLocked;

  return <RouteBase>[
    GoRoute(
      path: AppRoutes.loginOption,
      name: 'loginOption',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => const LoginOptionScreen(),
    ),
    GoRoute(
      path: AppRoutes.login,
      name: 'login',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) {
        final resolvedPortal =
            _resolveRoutePortal(state, fallbackPortal: portal) ?? portal;

        return LoginScreen(
          portal: resolvedPortal,
          lockPortal: effectiveLock,
          appSource: appSource,
          onLoginSuccess: onLoginSuccess == null
              ? null
              : () => onLoginSuccess(context, resolvedPortal),
        );
      },
    ),
  ];
}
