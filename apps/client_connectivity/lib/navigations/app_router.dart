// matrixsphere/lib/navigations/app_router.dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:logger/logger.dart';

import 'package:matrix_sphere/navigations/app_navigator.dart';
import 'package:matrix_sphere/navigations/app_routes.dart';
import 'package:matrix_sphere/navigations/auth_routes.dart';
import 'package:matrix_sphere/navigations/context_navigation.dart';
import 'package:matrix_sphere/navigations/fullscreen_routes.dart';
import 'package:matrix_sphere/navigations/shell_route.dart';

import 'app_branches.dart';
import 'client_routes.dart';

final Logger logger = Logger();
final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();

/// Ganti dengan pengecekan sesi asli (Firebase Auth / MatrixSessionAuth / unifiedService)
bool isMatrixAuthenticated() => false;

/// Route yang boleh diakses guest (Home + auth routes)
const Set<String> _guestAllowedPrefixes = <String>{
  AppRoutes.home,
  AppRoutes.login,
};

String? consumeMatrixRejectMessage() => null;

final GoRouter appRouter = GoRouter(
  initialLocation: AppRoutes.home,
  debugLogDiagnostics: true,
  navigatorKey: rootNavigatorKey,
  redirect: (BuildContext context, GoRouterState state) {
    final path = state.uri.path;
    final loggedIn = isMatrixAuthenticated();

    final isGuestAllowed = _guestAllowedPrefixes.any(
      (prefix) => path == prefix || path.startsWith('$prefix/'),
    );

    // Biarkan guest tetap di Home atau masuk ke halaman login
    if (!loggedIn && !isGuestAllowed) {
      final encodedFrom = Uri.encodeComponent(state.uri.toString());
      return '/login?from=$encodedFrom';
    }

    // Jika sudah login dan masih di /login, arahkan ke tujuan asal atau Home
    if (loggedIn && path == AppRoutes.login) {
      final from = state.uri.queryParameters['from'];
      if (from != null && from.isNotEmpty) {
        return Uri.decodeComponent(from);
      }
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
    ...clientRoutes(rootNavigatorKey: rootNavigatorKey),
  ],
);
