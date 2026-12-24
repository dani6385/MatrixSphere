// D:/matrixsphere/lib/navigations/app_router.dart
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:logger/logger.dart';
import 'package:matrix_sphere/navigations/app_navigator.dart';
import 'package:matrix_sphere/navigations/app_routes.dart';
import 'package:matrix_sphere/navigations/auth_routes.dart';
import 'package:matrix_sphere/navigations/context_navigation.dart';
import 'package:matrix_sphere/navigations/fullscreen_routes.dart';
import 'package:matrix_sphere/navigations/matrix_routes.dart';
import 'package:matrix_sphere/navigations/shell_route.dart';
import 'package:shared_services/shared_services.dart';
import 'app_branches.dart';

final Logger logger = Logger();
final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();
final Set<String> _loggedMissingRoutes = <String>{};

GoRouter createMatrixRouter() {
  return GoRouter(
    initialLocation: AppRoutes.home,
    debugLogDiagnostics: true,
    navigatorKey: rootNavigatorKey,
    errorBuilder: (BuildContext context, GoRouterState state) {
      final failedPath = state.uri.toString();
      final extraMap = state.extra is Map ? state.extra as Map : null;
      final targetUid = extraMap?['targetUid']?.toString();
      final dedupKey = '$failedPath|${targetUid ?? ''}';

      if (_loggedMissingRoutes.add(dedupKey)) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          unawaited(
            UnifiedService.instance
                .logRouteNotFound(
                  failedPath: failedPath,
                  targetUid: targetUid,
                  recordNonFatalCrash: false,
                )
                .catchError((_) {}),
          );
        });
      }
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
                Text(
                  'Path yang error: ${state.uri.toString()}',
                  textAlign: TextAlign.center,
                ),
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
      ...matrixRoutes(rootNavigatorKey: rootNavigatorKey),
    ],
  );
}

final GoRouter appRouter = createMatrixRouter();
