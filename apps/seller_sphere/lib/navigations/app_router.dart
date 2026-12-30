// matrixsphere/apps/seller_sphere/lib/navigations/app_router.dart
import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:logger/logger.dart';
import 'app_navigator.dart';

import 'package:matrix_sphere/navigations/app_routes.dart';
import 'package:matrix_sphere/navigations/auth_routes.dart';
import 'package:matrix_sphere/navigations/context_navigation.dart';
import 'package:matrix_sphere/navigations/fullscreen_routes.dart';
import 'package:matrix_sphere/navigations/refresh_stream.dart';
import 'package:matrix_sphere/navigations/shell_route.dart';
import 'package:matrix_sphere/navigations/telemetry_observer.dart';
import 'package:matrix_sphere/navigations/app_extractor.dart';
import 'package:shared_services/shared_services.dart';

import 'app_branches.dart';

import 'seller_role_guard.dart';
import 'seller_routes.dart';

final Logger logger = Logger();
final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();
final Set<String> _loggedMissingRoutes = <String>{};

final GoRouter appRouter = GoRouter(
  initialLocation: AppRoutes.loginOption,
  debugLogDiagnostics: true,
  navigatorKey: rootNavigatorKey,
  refreshListenable: Listenable.merge([
    RefreshStream(FirebaseAuth.instance.authStateChanges()),
    SellerRoleGuard.instance,
  ]),
  observers: <NavigatorObserver>[TelemetryObserver()],
  redirect: (BuildContext context, GoRouterState state) {
    final User? currentUser = FirebaseAuth.instance.currentUser;
    final String location = state.matchedLocation;
    final String rawPath = state.uri.path;
    final bool isLoggedIn = currentUser != null;
    final SellerRoleSession guardSession = SellerRoleGuard.instance.session;

    logger.i(
      '--- Seller REDIRECT --- LoggedIn: $isLoggedIn | '
      'HasShopUid: ${guardSession.hasValidShopUid} | '
      'CanAccessSeller: ${guardSession.canAccessSellerSphere} | '
      'TrackingId: ${DeviceTracker.instance.cachedInstallId ?? 'pending'} | '
      'Location: $location | Path: $rawPath',
    );

    // Seluruh pengecekan login akun Shop Sphere + kepemilikan shopUid
    // dipusatkan di SellerRoleGuard agar tidak terjadi redirect loop.
    return SellerRoleGuard.instance.redirect(context, state);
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
                app: MatrixAppSource.sellerSphere,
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
      appSource: MatrixAppSource.sellerSphere,
      portalLabel: 'Seller Sphere',
      shopRegisterRoute: AppRoutes.shopRegistration,
      loginNotes: const [
        'Akun Terdaftar Seller Sphere:',
        '• Wajib login menggunakan akun Shop Sphere yang sudah terdaftar',
        '• Wajib memiliki shopId aktif yang sudah disetujui Matrix Sphere',
      ],
      onValidateAccess: (user) async {
        final allowed =
            await SellerRoleGuard.instance.checkCanAccessSeller(user.uid);
        if (!allowed) {
          final session = SellerRoleGuard.instance.session;
          final missingShopId = !session.hasValidShopId;
          SellerRoleGuard.instance.clearSession();
          return LoginAccessResult.deny(
            missingShopId
                ? 'Anda belum memiliki toko. Segera lakukan pendaftaran toko.'
                : (session.deniedReason ??
                    'Toko Anda belum mendapat approval dari Matrix Sphere.'),
            signOutOnReject: true,
            actionLabel: missingShopId ? 'Daftar Toko' : null,
            actionRoute: missingShopId ? AppRoutes.shopRegistration : null,
          );
        }
        return const LoginAccessResult.allow();
      },
    ),
    shellRoute(
      shellBuilder: (context, state, navigationShell) {
        return AppNavigator(navigationShell: navigationShell);
      },
      branches: appBranches,
    ),
    ...fullScreenRoutes(
      rootNavigatorKey: rootNavigatorKey,
      appSource: MatrixAppSource.sellerSphere,
    ),
    ...sellerRoutes(rootNavigatorKey: rootNavigatorKey),
  ],
);
