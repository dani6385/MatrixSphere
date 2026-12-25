// D:/matrixsphere/lib/navigations/app_router.dart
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
import 'package:matrix_sphere/navigations/matrix_routes.dart';
import 'package:matrix_sphere/navigations/refresh_stream.dart';
import 'package:matrix_sphere/navigations/shell_route.dart';
import 'package:shared_services/shared_services.dart';
import 'app_branches.dart';
import 'matrix_role_guard.dart';

final Logger logger = Logger();
final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();
final Set<String> _loggedMissingRoutes = <String>{};

PortalAccessPolicy buildMatrixAccessPolicy({
  bool isOwner = false,
  bool isWorker = false,
  String? shopId,
}) {
  final cleanShopId = shopId?.trim();
  return PortalAccessPolicy(
    appSource: MatrixAppSource.matrixSphere,
    isOwner: isOwner,
    isShopOwner: false,
    isSellerWorker: isWorker && !isOwner,
    shopId: (cleanShopId != null && cleanShopId.isNotEmpty)
        ? cleanShopId
        : null,
  );
}

class _MatrixAccessNotifier extends ChangeNotifier {
  final MatrixRoleGuard _guard;

  String? _checkedUid;
  bool? _isAllowed;
  bool _isChecking = false;
  String? _rejectMessage;

  _MatrixAccessNotifier({MatrixRoleGuard? guard})
    : _guard = guard ?? MatrixRoleGuard();

  bool? allowanceFor(String uid) => _checkedUid == uid ? _isAllowed : null;
  bool isCheckingFor(String uid) => _isChecking && _checkedUid == uid;
  String? get rejectMessage => _rejectMessage;

  String? consumeRejectMessage() {
    final msg = _rejectMessage;
    _rejectMessage = null;
    return msg;
  }

  void reset() {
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
    _rejectMessage = null;
    notifyListeners();

    try {
      final allowed = await _guard.verifyMatrixAccess(
        onRejected: (msg) {
          _rejectMessage = msg;
          logger.w('Akses toko ditolak untuk $targetUid: $msg');
        },
      );
      if (_checkedUid != targetUid) return;
      _isAllowed = allowed;
    } catch (e, stack) {
      if (_checkedUid != targetUid) return;
      logger.e(
        'Gagal memverifikasi akses toko: $e',
        error: e,
        stackTrace: stack,
      );
      _isAllowed = false;
    } finally {
      if (_checkedUid == targetUid) {
        _isChecking = false;
      }
      notifyListeners();
    }
  }
}

final _MatrixAccessNotifier _matrixAccessNotifier = _MatrixAccessNotifier();

PortalAccessPolicy get currentMatrixAccessPolicy {
  final uid = FirebaseAuth.instance.currentUser?.uid;
  final allowed = uid != null
      ? (_matrixAccessNotifier.allowanceFor(uid) ?? false)
      : false;
  return buildMatrixAccessPolicy(isOwner: allowed);
}

String? consumeMatrixRejectMessage() =>
    _matrixAccessNotifier.consumeRejectMessage();

GoRouter createMatrixRouter() {
  return GoRouter(
    initialLocation: AppRoutes.home,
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
          location == AppRoutes.login ||
          location == AppRoutes.loginOption ||
          location == AppRoutes.userRegistration;

      logger.i(
        '--- Matrix REDIRECT --- LoggedIn: ${currentUser != null} | Location: $location',
      );

      if (currentUser == null) {
        _matrixAccessNotifier.reset();
        return isAuthRoute ? null : AppRoutes.loginOption;
      }

      final String uid = currentUser.uid;
      final bool? allowed = _matrixAccessNotifier.allowanceFor(uid);
      logger.i('MatrixAccess for $uid -> allowed: $allowed');

      if (allowed == null) {
        if (!_matrixAccessNotifier.isCheckingFor(uid)) {
          unawaited(_matrixAccessNotifier.verify(uid));
        }
        return isAuthRoute ? null : AppRoutes.loginOption;
      }

      if (!allowed) {
        if (location != AppRoutes.userRegistration) {
          return AppRoutes.userRegistration;
        }
        return null;
      }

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
      ...authRoutes(
        rootNavigatorKey: rootNavigatorKey,
        /*defaultPortal: MatrixLoginPortals.matrixSphere,
        lockPortalSelection: true,*/
      ),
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
}

final GoRouter appRouter = createMatrixRouter();
