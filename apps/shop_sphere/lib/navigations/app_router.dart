// D:/matrixsphere/lib/navigations/app_router.dart
import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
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

final Logger logger = Logger();
final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();
final Set<String> _loggedMissingRoutes = <String>{};

class _RoleGuardNotifier extends ChangeNotifier {
  String? _uid;
  bool? _allowed;
  bool _checking = false;

  bool? allowanceFor(String uid) => _uid == uid ? _allowed : null;
  bool isCheckingFor(String uid) => _checking && _uid == uid;

  void reset() {
    if (_uid == null && _allowed == null && !_checking) return;
    _uid = null;
    _allowed = null;
    _checking = false;
    notifyListeners();
  }

  Future<void> verify(String uid) async {
    final target = uid.trim();
    if (target.isEmpty) return;
    if (_checking && _uid == target) return;
    if (!_checking && _uid == target && _allowed != null) return;

    _uid = target;
    _allowed = null;
    _checking = true;
    notifyListeners();

    try {
      final ok = await matrixRoleGuard(uid: target);
      if (_uid != target) return;
      _allowed = ok;
    } catch (e, stack) {
      if (_uid != target) return;
      logger.e('Gagal cek matrixRoleGuard: $e', error: e, stackTrace: stack);
      _allowed = false;
    } finally {
      if (_uid == target) _checking = false;
      notifyListeners();
    }
  }
}

final _RoleGuardNotifier _roleGuardNotifier = _RoleGuardNotifier();

GoRouter createMatrixRouter() {
  return GoRouter(
    initialLocation: AppRoutes.home,
    debugLogDiagnostics: true,
    navigatorKey: rootNavigatorKey,
    refreshListenable: _roleGuardNotifier,
    redirect: (BuildContext context, GoRouterState state) {
      final String location = state.matchedLocation;
      final bool isAuthRoute =
          location == AppRoutes.login ||
          location == AppRoutes.loginOptions;

      final User? user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        _roleGuardNotifier.reset();
        return isAuthRoute ? null : AppRoutes.login;
      }

      final String uid = user.uid;
      final bool? allowed = _roleGuardNotifier.allowanceFor(uid);
      if (allowed == null) {
        if (!_roleGuardNotifier.isCheckingFor(uid)) {
          unawaited(_roleGuardNotifier.verify(uid));
        }
        return null;
      }

      if (!allowed) {
        return location == AppRoutes.userRegistration
            ? null
            : AppRoutes.userRegistration;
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
      ...authRoutes(rootNavigatorKey: rootNavigatorKey),
      shellRoute(
        shellBuilder: (context, state, navigationShell) {
          return AppNavigator(navigationShell: navigationShell);
        },
        branches: appBranches,
      ),
      ...fullScreenRoutes(rootNavigatorKey: rootNavigatorKey),
      //...matrixRoutes(rootNavigatorKey: rootNavigatorKey),
    ],
  );
}

final GoRouter appRouter = createMatrixRouter();
