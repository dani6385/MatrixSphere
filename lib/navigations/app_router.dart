// matrixsphere/lib/navigations/app_router.dart
import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:logger/logger.dart';
import 'package:shared_services/shared_services.dart';
import 'context_navigation.dart';
import 'matrix_routes.dart';
import 'fullscreen_routes.dart';
import 'matrix_role_guard.dart';
import 'refresh_stream.dart';
import 'app_branches.dart';
import 'app_navigator.dart';
import 'app_routes.dart';
import 'auth_routes.dart';
import 'shell_route.dart';

final Logger logger = Logger();
final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();
final Set<String> _loggedMissingRoutes = <String>{};

class _MatrixAccessNotifier extends ChangeNotifier {
  final MatrixRoleGuard _guard;
  final Logger _logger;

  String? _checkedUid;
  bool? _isAllowed;
  RoleGuardDecisionResult? _lastResult;
  bool _isChecking = false;
  String? _rejectMessage;
  String? _welcomeMessage;

  _MatrixAccessNotifier({MatrixRoleGuard? guard, Logger? logger})
    : _logger = logger ?? Logger(),
      _guard = guard ?? MatrixRoleGuard(logger: logger ?? Logger());

  bool? allowanceFor(String uid) => _checkedUid == uid ? _isAllowed : null;
  RoleGuardDecisionResult? resultFor(String uid) =>
      _checkedUid == uid ? _lastResult : null;
  bool isCheckingFor(String uid) => _isChecking && _checkedUid == uid;
  String? get rejectMessage => _rejectMessage;
  String? get welcomeMessage => _welcomeMessage;

  void reset() {
    final hadState =
        _checkedUid != null ||
        _isAllowed != null ||
        _lastResult != null ||
        _isChecking ||
        _rejectMessage != null ||
        _welcomeMessage != null;
    _checkedUid = null;
    _isAllowed = null;
    _lastResult = null;
    _isChecking = false;
    _rejectMessage = null;
    _welcomeMessage = null;
    if (hadState) notifyListeners();
  }

  Future<void> verify(String uid, {bool forceRefresh = false}) async {
    final targetUid = uid.trim();
    if (targetUid.isEmpty) return;
    if (!forceRefresh && _isChecking && _checkedUid == targetUid) return;
    if (!forceRefresh &&
        !_isChecking &&
        _checkedUid == targetUid &&
        _isAllowed != null) {
      return;
    }

    _isChecking = true;
    _checkedUid = targetUid;
    _isAllowed = null;
    _lastResult = null;
    _rejectMessage = null;
    _welcomeMessage = null;
    matrixRejectMessageNotifier.value = null;
    notifyListeners();

    try {
      final result = await _guard.evaluateMatrixAccess(signOutOnReject: false);
      if (_checkedUid != targetUid) return;

      _lastResult = result;
      _isAllowed = result.isAllowed;

      if (result.isAllowed) {
        final currentUser = FirebaseAuth.instance.currentUser;
        final name = currentUser?.displayName?.trim();
        _welcomeMessage = (name != null && name.isNotEmpty)
            ? 'Selamat datang, $name!'
            : 'Selamat datang di Matrix Sphere!';
        _rejectMessage = null;
        matrixRejectMessageNotifier.value = null;
      } else {
        final msg = (result.rejectMessage ?? '').trim().isNotEmpty
            ? result.rejectMessage!.trim()
            : 'Maaf, Anda tidak terdaftar sebagai anggota Matrix Sphere.';
        _logger.i(msg);
        _welcomeMessage = null;
        _rejectMessage = msg;
        matrixRejectMessageNotifier.value = msg;

        if (FirebaseAuth.instance.currentUser?.uid == targetUid) {
          await FirebaseAuth.instance.signOut();
        }
      }
    } catch (e) {
      if (_checkedUid != targetUid) return;
      final msg = 'Gagal memverifikasi akses Matrix Sphere: $e';
      _logger.i(msg);
      _lastResult = null;
      _isAllowed = false;
      _welcomeMessage = null;
      _rejectMessage = msg;
      matrixRejectMessageNotifier.value = msg;
    } finally {
      if (_checkedUid == targetUid) {
        _isChecking = false;
      }
      notifyListeners();
    }
  }
}

final ValueNotifier<String?> matrixRejectMessageNotifier =
    ValueNotifier<String?>(null);

final _MatrixAccessNotifier _matrixAccessNotifier = _MatrixAccessNotifier(
  logger: logger,
);

RoleGuardDecisionResult? get currentMatrixAccessResult {
  final uid = FirebaseAuth.instance.currentUser?.uid;
  if (uid == null) return null;
  return _matrixAccessNotifier.resultFor(uid);
}

Future<void> refreshMatrixAccessStatus() async {
  final uid = FirebaseAuth.instance.currentUser?.uid;
  if (uid != null && uid.trim().isNotEmpty) {
    await _matrixAccessNotifier.verify(uid, forceRefresh: true);
  }
}

String? consumeMatrixRejectMessage() {
  final msg =
      matrixRejectMessageNotifier.value ?? _matrixAccessNotifier.rejectMessage;
  matrixRejectMessageNotifier.value = null;
  _matrixAccessNotifier._rejectMessage = null;
  return msg;
}

final GoRouter appRouter = GoRouter(
  initialLocation: AppRoutes.loginOption,
  debugLogDiagnostics: true,
  navigatorKey: rootNavigatorKey,
  refreshListenable: Listenable.merge([
    RefreshStream(FirebaseAuth.instance.authStateChanges()),
    _matrixAccessNotifier,
    matrixSessionAuth,
  ]),
  redirect: (BuildContext context, GoRouterState state) {
    final User? currentUser = FirebaseAuth.instance.currentUser;
    final String location = state.matchedLocation;

    final bool isAuthRoute =
        location == AppRoutes.login || location == AppRoutes.loginOption;

    logger.i(
      '--- MATRIX REDIRECT --- LoggedIn: ${currentUser != null} '
      '(${currentUser?.uid}) | Location: $location',
    );

    // 1. Belum login -> arahkan ke loginOption (atau biarkan jika sudah di login/loginOption)
    if (currentUser == null) {
      _matrixAccessNotifier.reset();
      return isAuthRoute ? null : AppRoutes.loginOption;
    }

    // 2. Sudah login FirebaseAuth -> cek akses MatrixRoleGuard
    final String uid = currentUser.uid;
    final bool? allowed = _matrixAccessNotifier.allowanceFor(uid);
    logger.i('MatrixAccess for $uid -> allowed: $allowed');

    // Sedang / belum dicek
    if (allowed == null) {
      if (!_matrixAccessNotifier.isCheckingFor(uid)) {
        unawaited(_matrixAccessNotifier.verify(uid));
      }
      return isAuthRoute ? null : AppRoutes.loginOption;
    }

    // Ditolak oleh MatrixRoleGuard
    if (!allowed) {
      return isAuthRoute ? null : AppRoutes.loginOption;
    }

    // 3. Diizinkan -> keluar dari halaman auth menuju Home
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
    ...matrixROutes(rootNavigatorKey: rootNavigatorKey),
  ],
);
