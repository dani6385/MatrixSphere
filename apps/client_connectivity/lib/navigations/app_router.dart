// D:/matrixsphere/apps/client_connectivity/lib/navigations/app_router.dart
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
import 'package:shared_services/shared_services.dart';
import 'app_branches.dart';
import 'client_role_guard.dart';
import 'client_routes.dart';

final Logger logger = Logger();
final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();
final Set<String> _loggedMissingRoutes = <String>{};

PortalAccessPolicy buildClientAccessPolicy({
  bool isAllowed = false,
  String? clientId,
}) {
  final cleanId = clientId?.trim();
  return PortalAccessPolicy(
    appSource: MatrixAppSource.clientConnect,
    shopId: (cleanId != null && cleanId.isNotEmpty) ? cleanId : null,
  );
}

class _ClientAccessNotifier extends ChangeNotifier {
  final ClientRoleGuard _guard;

  String? _checkedUid;
  bool? _isAllowed;
  bool _isChecking = false;
  int _verifyGeneration = 0;
  String? _rejectMessage;

  _ClientAccessNotifier({ClientRoleGuard? guard})
    : _guard = guard ?? ClientRoleGuard();

  bool? allowanceFor(String uid) => _checkedUid == uid ? _isAllowed : null;
  bool isCheckingFor(String uid) => _isChecking && _checkedUid == uid;
  String? get rejectMessage => _rejectMessage;

  void reset() {
    _verifyGeneration++;
    final hadState =
        _checkedUid != null ||
        _isAllowed != null ||
        _isChecking ||
        _rejectMessage != null;
    _checkedUid = null;
    _isAllowed = null;
    _isChecking = false;
    _rejectMessage = null;
    if (hadState) notifyListeners();
  }

  Future<void> verify(
    String uid, {
    bool forceRefresh = false,
    bool signOutOnReject = false,
  }) async {
    final targetUid = uid.trim();
    if (targetUid.isEmpty) return;
    if (!forceRefresh && _isChecking && _checkedUid == targetUid) return;
    if (!forceRefresh &&
        !_isChecking &&
        _checkedUid == targetUid &&
        _isAllowed != null) {
      return;
    }

    final int generation = ++_verifyGeneration;
    _isChecking = true;
    _checkedUid = targetUid;
    _isAllowed = null;
    _rejectMessage = null;
    notifyListeners();

    try {
      final result = await _guard.evaluateClientAccess(
        onRejected: (msg) {
          if (generation == _verifyGeneration && _checkedUid == targetUid) {
            _rejectMessage = msg;
          }
          logger.w('Akses Client Connectivity ditolak untuk $targetUid: $msg');
        },
      );
      if (generation != _verifyGeneration || _checkedUid != targetUid) return;

      _isAllowed = result.isAllowed;

      if (!result.isAllowed &&
          signOutOnReject &&
          FirebaseAuth.instance.currentUser?.uid == targetUid) {
        await FirebaseAuth.instance.signOut();
      }
    } catch (e, stack) {
      if (generation != _verifyGeneration || _checkedUid != targetUid) return;
      logger.e(
        'Gagal memverifikasi akses Client Connectivity: $e',
        error: e,
        stackTrace: stack,
      );
      _rejectMessage = 'Gagal memverifikasi akses Client Connectivity: $e';
      _isAllowed = false;
    } finally {
      if (generation == _verifyGeneration && _checkedUid == targetUid) {
        _isChecking = false;
      }
      notifyListeners();
    }
  }
}

final _ClientAccessNotifier _clientAccessNotifier = _ClientAccessNotifier();

PortalAccessPolicy get currentClientAccessPolicy {
  final uid = FirebaseAuth.instance.currentUser?.uid;
  final allowed = uid != null
      ? (_clientAccessNotifier.allowanceFor(uid) ?? false)
      : false;
  return buildClientAccessPolicy(isAllowed: allowed, clientId: uid);
}

String? consumeClientRejectMessage() {
  final msg = _clientAccessNotifier._rejectMessage;
  _clientAccessNotifier._rejectMessage = null;
  return msg;
}

final GoRouter appRouter = GoRouter(
  initialLocation: AppRoutes.home,
  debugLogDiagnostics: true,
  navigatorKey: rootNavigatorKey,
  refreshListenable: Listenable.merge([
    RefreshStream(FirebaseAuth.instance.authStateChanges()),
    _clientAccessNotifier,
    matrixSessionAuth,
  ]),
  redirect: (BuildContext context, GoRouterState state) {
    final User? currentUser = FirebaseAuth.instance.currentUser;
    final String location = state.matchedLocation;
    final bool isAuthRoute =
        location == AppRoutes.login || location == AppRoutes.loginOption;
    final bool isHomeRoute = location == AppRoutes.home;
    final bool isGuestAllowedRoute = isHomeRoute || isAuthRoute;

    logger.i(
      '--- CLIENT REDIRECT --- LoggedIn: ${currentUser != null} | Location: $location',
    );

    // 1. Belum login: izinkan masuk/bertahan di Home (guest preview) atau auth route
    if (currentUser == null) {
      _clientAccessNotifier.reset();
      return isGuestAllowedRoute ? null : AppRoutes.home;
    }

    // 2. Sudah login FirebaseAuth -> cek akses ClientRoleGuard tanpa menendang dari Home
    final String uid = currentUser.uid;
    final bool? allowed = _clientAccessNotifier.allowanceFor(uid);
    logger.i('ClientAccess for $uid -> allowed: $allowed');

    if (allowed == null) {
      if (!_clientAccessNotifier.isCheckingFor(uid)) {
        unawaited(_clientAccessNotifier.verify(uid, signOutOnReject: false));
      }
      return isGuestAllowedRoute ? null : AppRoutes.home;
    }

    // 3. Jika ditolak guard, tetap di Home agar pesan/status bisa ditampilkan
    if (!allowed) {
      return isAuthRoute ? AppRoutes.home : null;
    }

    // 4. Sudah login & diizinkan: keluar dari auth route ke Home
    if (isAuthRoute) {
      return AppRoutes.home;
    }

    return null;
  },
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
    ...clientRoutes(rootNavigatorKey: rootNavigatorKey),
  ],
);
