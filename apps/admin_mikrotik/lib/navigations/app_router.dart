// apps/admin_mikrotik/lib/navigations/app_router.dart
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

import 'admin_role_guard.dart';
import 'admin_routes.dart';
import 'app_branches.dart';

final Logger logger = Logger();
final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();
final Set<String> _loggedMissingRoutes = <String>{};

PortalAccessPolicy buildClientAccessPolicy({
  bool isAllowed = false,
  String? clientId,
}) {
  final cleanId = clientId?.trim();
  return PortalAccessPolicy(
    appSource: MatrixAppSource.adminMikrotik,
    isOwner: false,
    isShopOwner: false,
    isSellerWorker: false,
    shopId: (cleanId != null && cleanId.isNotEmpty) ? cleanId : null,
  );
}

class _AdminAccessNotifier extends ChangeNotifier {
  final AdminRoleGuard _guard;
  final Logger _logger;

  String? _checkedUid;
  bool? _isAllowed;
  bool _isChecking = false;
  int _verifyGeneration = 0;
  String? _rejectMessage;
  String? _welcomeMessage;
  AdminGuardDecisionResult? _lastResult;

  _AdminAccessNotifier({AdminRoleGuard? guard, Logger? logger})
    : _logger = logger ?? Logger(),
      _guard = guard ?? AdminRoleGuard(logger: logger ?? Logger());

  bool? allowanceFor(String uid) => _checkedUid == uid ? _isAllowed : null;
  bool isCheckingFor(String uid) => _isChecking && _checkedUid == uid;
  String? get rejectMessage => _rejectMessage;
  String? get welcomeMessage => _welcomeMessage;
  AdminGuardDecisionResult? get lastResult => _lastResult;

  void reset() {
    _verifyGeneration++;
    final hadState =
        _checkedUid != null ||
        _isAllowed != null ||
        _isChecking ||
        _rejectMessage != null ||
        _welcomeMessage != null ||
        _lastResult != null;
    _checkedUid = null;
    _isAllowed = null;
    _isChecking = false;
    _rejectMessage = null;
    _welcomeMessage = null;
    _lastResult = null;
    if (hadState) notifyListeners();
  }

  Future<void> verify(String uid, {bool signOutOnReject = false}) async {
    final targetUid = uid.trim();
    if (targetUid.isEmpty) return;
    if (_isChecking && _checkedUid == targetUid) return;

    final int generation = ++_verifyGeneration;
    _isChecking = true;
    _checkedUid = targetUid;
    _isAllowed = null;
    _rejectMessage = null;
    _welcomeMessage = null;
    _lastResult = null;
    matrixRejectMessageNotifier.value = null;
    notifyListeners();

    try {
      final result = await _guard.evaluateAdminAccess(
        signOutOnReject: false, // dikontrol eksplisit di bawah agar tidak race
      );
      if (generation != _verifyGeneration || _checkedUid != targetUid) return;

      _lastResult = result;
      _isAllowed = result.isAllowed;

      if (result.isAllowed) {
        final currentUser = FirebaseAuth.instance.currentUser;
        final name = currentUser?.displayName?.trim();
        _welcomeMessage = (name != null && name.isNotEmpty)
            ? 'Selamat datang, $name!'
            : 'Selamat datang di Admin Mikrotik!';
        _rejectMessage = null;
        matrixRejectMessageNotifier.value = null;
      } else {
        final msg = (result.rejectMessage ?? '').trim().isNotEmpty
            ? result.rejectMessage!.trim()
            : 'Maaf, Anda tidak terdaftar sebagai anggota Admin Mikrotik.';
        _logger.i(msg);
        _welcomeMessage = null;
        _rejectMessage = msg;
        matrixRejectMessageNotifier.value = msg;

        if (signOutOnReject &&
            FirebaseAuth.instance.currentUser?.uid == targetUid) {
          await FirebaseAuth.instance.signOut();
        }
      }
    } catch (e) {
      if (generation != _verifyGeneration || _checkedUid != targetUid) return;
      final msg = 'Gagal memverifikasi akses Admin Mikrotik: $e';
      _logger.i(msg);
      _isAllowed = false;
      _welcomeMessage = null;
      _rejectMessage = msg;
      matrixRejectMessageNotifier.value = msg;
    } finally {
      if (generation == _verifyGeneration && _checkedUid == targetUid) {
        _isChecking = false;
      }
      notifyListeners();
    }
  }
}

final ValueNotifier<String?> matrixRejectMessageNotifier =
    ValueNotifier<String?>(null);

final _AdminAccessNotifier _adminAccessNotifier = _AdminAccessNotifier(
  logger: logger,
);

AdminGuardDecisionResult? get currentAdminGuardResult =>
    _adminAccessNotifier.lastResult;

String? consumeMatrixRejectMessage() {
  final msg =
      matrixRejectMessageNotifier.value ?? _adminAccessNotifier.rejectMessage;
  matrixRejectMessageNotifier.value = null;
  _adminAccessNotifier._rejectMessage = null;
  return msg;
}

final GoRouter appRouter = GoRouter(
  initialLocation: AppRoutes.home,
  debugLogDiagnostics: true,
  navigatorKey: rootNavigatorKey,
  refreshListenable: Listenable.merge([
    RefreshStream(FirebaseAuth.instance.authStateChanges()),
    _adminAccessNotifier,
    matrixSessionAuth,
  ]),
  redirect: (BuildContext context, GoRouterState state) {
    final User? currentUser = FirebaseAuth.instance.currentUser;
    final String location = state.matchedLocation;

    final bool isAuthRoute =
        location == AppRoutes.login || location == AppRoutes.loginOption;
    final bool isHomeRoute = location == AppRoutes.home;

    logger.i(
      '--- Admin REDIRECT --- LoggedIn: ${currentUser != null} '
      '(${currentUser?.uid}) | Location: $location',
    );

    // 1. Belum login: biarkan di Home (guest preview) atau halaman auth
    if (currentUser == null) {
      _adminAccessNotifier.reset();
      return (isHomeRoute || isAuthRoute) ? null : AppRoutes.home;
    }

    // 2. Sudah login FirebaseAuth -> verifikasi akses via AdminRoleGuard
    final String uid = currentUser.uid;
    final bool? allowed = _adminAccessNotifier.allowanceFor(uid);
    logger.i('AdminAccess for $uid -> allowed: $allowed');

    if (allowed == null) {
      if (!_adminAccessNotifier.isCheckingFor(uid)) {
        // Biarkan tetap di Home/auth saat verifikasi berjalan
        unawaited(_adminAccessNotifier.verify(uid, signOutOnReject: false));
      }
      return (isHomeRoute || isAuthRoute) ? null : AppRoutes.home;
    }

    // 3. Ditolak guard: tetap di Home agar pesan penolakan bisa dibaca di EndDrawer
    if (!allowed) {
      return isAuthRoute ? AppRoutes.home : null;
    }

    // 4. Diizinkan: keluar dari halaman auth menuju Home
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
    ...adminRoutes(rootNavigatorKey: rootNavigatorKey),
  ],
);
