// matrixsphere/apps/client_sphere/lib/navigations/app_router.dart
import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:logger/logger.dart';
import 'package:matrix_sphere/navigations/app_navigator.dart';

import 'package:matrix_sphere/navigations/app_routes.dart';
import 'package:matrix_sphere/navigations/auth_routes.dart';
import 'package:matrix_sphere/navigations/context_navigation.dart';
import 'package:matrix_sphere/navigations/fullscreen_routes.dart';
import 'package:matrix_sphere/navigations/refresh_stream.dart';
import 'package:matrix_sphere/navigations/shell_route.dart';
import 'package:matrix_sphere/navigations/telemetry_observer.dart';
import 'package:shared_services/shared_services.dart';

import 'app_branches.dart';
import 'client_role_guard.dart';
import 'client_routes.dart';

final Logger logger = Logger();
final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();
final Set<String> _loggedMissingRoutes = <String>{};

final GoRouter appRouter = GoRouter(
  initialLocation: AppRoutes.home,
  debugLogDiagnostics: true,
  navigatorKey: rootNavigatorKey,
  refreshListenable: Listenable.merge([
    RefreshStream(FirebaseAuth.instance.authStateChanges()),
  ]),
  observers: <NavigatorObserver>[TelemetryObserver()],
  redirect: (BuildContext context, GoRouterState state) {
    final User? currentUser = FirebaseAuth.instance.currentUser;
    final String location = state.matchedLocation;
    final String rawPath = state.uri.path;
    final bool isAuthRoute =
        location == AppRoutes.login ||
        location == AppRoutes.loginOption ||
        location == AppRoutes.userRegistration;

    logger.i(
      '--- Client REDIRECT --- LoggedIn: ${currentUser != null} | '
      'TrackingId: ${DeviceTracker.instance.cachedInstallId ?? 'pending'} | '
      'Location: $location | Path: $rawPath',
    );

    // Jika sudah login dan membuka halaman login/opsi login, arahkan ke Home.
    if (currentUser != null &&
        (location == AppRoutes.login || location == AppRoutes.loginOption)) {
      return AppRoutes.home;
    }

    // Jika belum login, izinkan masuk ke rute auth (karena dipicu dari endDrawer),
    // namun jika ada guard lain yang mencoba mengarahkan rute non-auth ke loginOption,
    // biarkan tetap ke Home untuk alur guest.
    if (isAuthRoute) {
      return null;
    }

    return ClientRoleGuard.instance.redirect(context, state);
  },
  errorBuilder: (BuildContext context, GoRouterState state) {
    final failedPath = state.uri.toString();
    final extraMap = state.extra is Map ? state.extra as Map : null;
    final targetUid = extraMap?['targetUid']?.toString();
    final fromRoute = UnifiedService.instance.currentRoute ?? '-';
    final dedupKey = '$failedPath|${targetUid ?? ''}';

    if (_loggedMissingRoutes.add(dedupKey)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        unawaited(
          UnifiedService.instance
              .logRouteNotFound(
                app: MatrixAppSource.clientConnect,
                failedPath: failedPath,
                fromRoute: fromRoute,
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
    ...authRoutes(
      rootNavigatorKey: rootNavigatorKey,
      appSource: MatrixAppSource.clientConnect,
      portalLabel: 'Client Connect',
    ),
    shellRoute(
      shellBuilder: (context, state, navigationShell) {
        return AppNavigator(navigationShell: navigationShell);
      },
      branches: appBranches,
    ),
    ...fullScreenRoutes(rootNavigatorKey: rootNavigatorKey),
    ...clientRoutes(rootNavigatorKey: rootNavigatorKey),
  ],
);
