// matrixsphere/lib/navigations/app_router.dart
import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:logger/logger.dart';
import 'package:matrix_sphere/navigations/app_branches.dart';
import 'package:matrix_sphere/navigations/app_navigator.dart';
import 'package:matrix_sphere/navigations/app_routes.dart';
import 'package:matrix_sphere/navigations/auth_routes.dart';
import 'package:matrix_sphere/navigations/context_navigation.dart';
import 'package:matrix_sphere/navigations/fullscreen_routes.dart';
import 'package:matrix_sphere/navigations/refresh_stream.dart';
import 'package:matrix_sphere/navigations/shell_route.dart';
import 'package:shared_services/shared_services.dart';
import 'client_role_guard.dart';

final Logger logger = Logger();
final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();
final Set<String> _loggedMissingRoutes = <String>{};

class _ClientAccessNotifier extends ChangeNotifier {
  final ClientRoleGuard _guard;
  final Logger _logger;

  String? _checkedUid;
  bool? _isAllowed;
  bool _isChecking = false;
  String? _rejectMessage;
  String? _welcomeMessage;

  _ClientAccessNotifier({ClientRoleGuard? guard, Logger? logger})
    : _logger = logger ?? Logger(),
      _guard = guard ?? ClientRoleGuard(logger: logger ?? Logger());

  bool? allowanceFor(String uid) => _checkedUid == uid ? _isAllowed : null;
  bool isCheckingFor(String uid) => _isChecking && _checkedUid == uid;
  String? get rejectMessage => _rejectMessage;
  String? get welcomeMessage => _welcomeMessage;

  void reset() {
    final hadState =
        _checkedUid != null ||
        _isAllowed != null ||
        _isChecking ||
        _rejectMessage != null ||
        _welcomeMessage != null;
    _checkedUid = null;
    _isAllowed = null;
    _isChecking = false;
    _rejectMessage = null;
    _welcomeMessage = null;
    if (hadState) notifyListeners();
  }

  Future<void> verify(String uid) async {
    final targetUid = uid.trim();
    if (targetUid.isEmpty) return;
    if (_isChecking && _checkedUid == targetUid) return;

    _isChecking = true;
    _checkedUid = targetUid;
    _isAllowed = null;
    _rejectMessage = null;
    _welcomeMessage = null;
    matrixRejectMessageNotifier.value = null;
    notifyListeners();

    try {
      final result = await _guard.evaluateClientAccess(signOutOnReject: false);
      if (_checkedUid != targetUid) return;

      _isAllowed = result.isAllowed;

      if (result.isAllowed) {
        final currentUser = FirebaseAuth.instance.currentUser;
        final name = currentUser?.displayName?.trim();
        _welcomeMessage = (name != null && name.isNotEmpty)
            ? 'Selamat datang, $name!'
            : 'Selamat datang di Client Connectivity!';
        _rejectMessage = null;
        matrixRejectMessageNotifier.value = null;
      } else {
        final msg = (result.rejectMessage ?? '').trim().isNotEmpty
            ? result.rejectMessage!.trim()
            : 'Maaf, Anda tidak terdaftar sebagai anggota Client Connectivity.';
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
      final msg = 'Gagal memverifikasi akses Client Connectivity: $e';
      _logger.i(msg);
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

final _ClientAccessNotifier _clientAccessNotifier = _ClientAccessNotifier(
  logger: logger,
);

String? consumeMatrixRejectMessage() {
  final msg =
      matrixRejectMessageNotifier.value ?? _clientAccessNotifier.rejectMessage;
  matrixRejectMessageNotifier.value = null;
  _clientAccessNotifier._rejectMessage = null;
  return msg;
}

final GoRouter appRouter = GoRouter(
  initialLocation: AppRoutes.loginOption,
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

    logger.i(
      '--- Client REDIRECT --- LoggedIn: ${currentUser != null} '
      '(${currentUser?.uid}) | Location: $location',
    );

    // 1. Belum login -> arahkan ke loginOption (atau biarkan jika sudah di login/loginOption)
    if (currentUser == null) {
      _clientAccessNotifier.reset();
      return isAuthRoute ? null : AppRoutes.loginOption;
    }

    // 2. Sudah login FirebaseAuth -> cek akses clientRoleGuard
    final String uid = currentUser.uid;
    final bool? allowed = _clientAccessNotifier.allowanceFor(uid);
    logger.i('ClientAccess for $uid -> allowed: $allowed');

    // Sedang / belum dicek
    if (allowed == null) {
      if (!_clientAccessNotifier.isCheckingFor(uid)) {
        unawaited(_clientAccessNotifier.verify(uid));
      }
      return isAuthRoute ? null : AppRoutes.loginOption;
    }

    // Ditolak oleh clientRoleGuard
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
    ...fullScreen(rootNavigatorKey: rootNavigatorKey),
    //...clientROutes(rootNavigatorKey: rootNavigatorKey),
  ],
);
