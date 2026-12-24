// D:/matrixsphere/apps/shop_sphere/lib/navigations/app_router.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:logger/logger.dart';
import 'package:matrix_sphere/navigations/app_routes.dart';
import 'package:matrix_sphere/navigations/auth_routes.dart';
import 'package:matrix_sphere/navigations/context_navigation.dart';
import 'package:matrix_sphere/navigations/fullscreen_routes.dart';
import 'package:matrix_sphere/navigations/shell_route.dart';
import 'package:shared_services/shared_services.dart';

import 'app_branches.dart';
import 'app_navigator.dart';
import 'shop_role_guard.dart';
import 'shop_routes.dart';
import 'telemetry_observer.dart';

final Logger logger = Logger();
final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();

String? consumeMatrixRejectMessage() => null;

final GoRouter appRouter = GoRouter(
  initialLocation: AppRoutes.home,
  debugLogDiagnostics: true,
  navigatorKey: rootNavigatorKey,
  refreshListenable: ShopRoleGuard.instance,
  redirect: (context, state) {
    final path = state.uri.path;
    if (path == '/' && AppRoutes.home != '/') {
      return AppRoutes.home;
    }
    return ShopRoleGuard.instance.redirect(context, state);
  },

  observers: <NavigatorObserver>[
    TelemetryObserver(app: MatrixAppSource.shopSphere),
  ],
  errorBuilder: (BuildContext context, GoRouterState state) {
    final failedPath = state.uri.toString();
    unawaited(
      telemetryService.logRouteNotFound(
        app: MatrixAppSource.shopSphere,
        failedPath: failedPath,
        fromRoute: telemetryService.currentRoute,
      ),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Halaman Tidak Ditemukan')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                'Oops! Terjadi kesalahan navigasi.',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text('Path yang error: $failedPath', textAlign: TextAlign.center),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () => context.goToHome(),
                child: const Text('Kembali ke Home'),
              ),
            ],
          ),
        ),
      ),
    );
  },
  routes: [
    ...authRoutes(rootNavigatorKey: rootNavigatorKey),
    shellRoute(
      shellBuilder: (context, state, navigationShell) {
        return AppNavigator(navigationShell: navigationShell);
      },
      branches: appBranches,
    ),
    ...fullScreenRoutes(rootNavigatorKey: rootNavigatorKey),
    ...shopRoutes(rootNavigatorKey: rootNavigatorKey),
  ],
);
