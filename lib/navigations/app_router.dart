// matrixsphere/lib/navigations/app_router.dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:logger/logger.dart';
import 'context_navigation.dart';
import 'fullscreen_routes.dart';

import 'matrix_routes.dart';
import 'refresh_stream.dart';
import 'app_branches.dart';
import 'app_navigator.dart';
import 'app_routes.dart';
import 'auth_routes.dart';
import 'shell_route.dart';

final Logger logger = Logger();
final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();

class _MatrixAccessNotifier extends ChangeNotifier {
  

  String? _checkedUid;
  bool? _isAllowed;
  bool _isChecking = false;
  String? _rejectMessage;
  String? _welcomeMessage;

  bool? allowanceFor(String uid) => _checkedUid == uid ? _isAllowed : null;
  bool isCheckingFor(String uid) => _isChecking && _checkedUid == uid;
  String? get rejectMessage => _rejectMessage;
  String? get welcomeMessage => _welcomeMessage;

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
}

final _MatrixAccessNotifier _matrixAccessNotifier = _MatrixAccessNotifier();

String? consumeMatrixRejectMessage() {
  final msg = _matrixAccessNotifier._rejectMessage;
  _matrixAccessNotifier._rejectMessage = null;
  return msg;
}

final GoRouter appRouter = GoRouter(
  initialLocation: AppRoutes.login,
  debugLogDiagnostics: true,
  navigatorKey: rootNavigatorKey,
  refreshListenable: Listenable.merge([
    RefreshStream(FirebaseAuth.instance.authStateChanges()),
    _matrixAccessNotifier,
  ]),
  redirect: (BuildContext context, GoRouterState state) {
    final User? currentUser = FirebaseAuth.instance.currentUser;
    final String location = state.matchedLocation;
    final bool isAuthRoute =
        location == AppRoutes.login || location == AppRoutes.loginOption;

    logger.i(
      '--- MATRIX REDIRECT --- LoggedIn: ${currentUser != null} | Location: $location',
    );

    if (currentUser == null) {
      _matrixAccessNotifier.reset();
      return isAuthRoute ? null : AppRoutes.login;
    }

    final String uid = currentUser.uid;
    final bool? allowed = _matrixAccessNotifier.allowanceFor(uid);
    logger.i('MatrixAccess for $uid -> allowed: $allowed');

    if (isAuthRoute) {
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
