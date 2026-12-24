// matrixsphere/lib/navigations/app_router.dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:logger/logger.dart';
import 'package:shared_services/shared_services.dart';
import 'context_navigation.dart';
import 'fullscreen_routes.dart';

import 'matrix_routes.dart';
import 'app_branches.dart';
import 'app_navigator.dart';
import 'app_routes.dart';
import 'auth_routes.dart';
import 'shell_route.dart';

final Logger logger = Logger();
final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();

/// Flag sesi lokal/hardcoded untuk pengujian (set true setelah login sukses).
final ValueNotifier<bool> localLoginSessionNotifier = ValueNotifier<bool>(false);

/// Dipakai jika ada pemanggil lama yang masih mengimpor fungsi ini.
String? consumeMatrixRejectMessage() => null;

bool _isAuthenticated() {
  final hasFirebaseUser = FirebaseAuth.instance.currentUser != null;
  return hasFirebaseUser || localLoginSessionNotifier.value;
}

final GoRouter appRouter = GoRouter(
  initialLocation: AppRoutes.loginOptions,
  debugLogDiagnostics: true,
  navigatorKey: rootNavigatorKey,
  refreshListenable: localLoginSessionNotifier,
  observers: [_TelemetryRouteObserver()],
  redirect: (BuildContext context, GoRouterState state) {
    final path = state.matchedLocation;
    final isAuthRoute =
        path == AppRoutes.loginOptions || path == '/login' || path.startsWith('/auth');
    final loggedIn = _isAuthenticated();

    if (!loggedIn && !isAuthRoute) {
      return AppRoutes.loginOptions;
    }

    if (loggedIn && path == AppRoutes.loginOptions) {
      return AppRoutes.home;
    }

    return null;
  },
  errorBuilder: (BuildContext context, GoRouterState state) {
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

class _TelemetryRouteObserver extends NavigatorObserver {
  void _syncRoute(Route<dynamic>? route) {
    final name = route?.settings.name;
    if (name != null && name.isNotEmpty) {
      UnifiedService.instance.setCurrentRoute(name);
    }
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _syncRoute(route);
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    _syncRoute(newRoute);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _syncRoute(previousRoute);
  }
}
