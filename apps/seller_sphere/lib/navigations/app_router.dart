// matrixsphere/apps/seller_sphere/lib/navigations/app_router.dart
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
import 'app_branches.dart';
import 'fullscreen_seller_routes.dart';
import 'seller_role_guard.dart';

final Logger logger = Logger();
final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();

class _SellerAccessNotifier extends ChangeNotifier {
  final SellerRoleGuard _guard;

  String? _checkedUid;
  bool? _isAllowed;
  bool _isChecking = false;
  String? _rejectMessage;

  _SellerAccessNotifier({SellerRoleGuard? guard})
      : _guard = guard ?? SellerRoleGuard();

  bool? allowanceFor(String uid) => _checkedUid == uid ? _isAllowed : null;
  bool isCheckingFor(String uid) => _isChecking && _checkedUid == uid;
  String? get rejectMessage => _rejectMessage;

  void reset() {
    final hadState = _checkedUid != null ||
        _isAllowed != null ||
        _isChecking ||
        _rejectMessage != null;
    _checkedUid = null;
    _isAllowed = null;
    _isChecking = false;
    _rejectMessage = null;
    if (hadState) notifyListeners();
  }

  Future<void> verify(String uid) async {
    if (_isChecking && _checkedUid == uid) return;
    _isChecking = true;
    _checkedUid = uid;
    _rejectMessage = null;

    try {
      final allowed = await _guard.verifySellerAccess(
        onRejected: (msg) {
          _rejectMessage = msg;
          logger.w('Akses Seller Sphere ditolak untuk $uid: $msg');
        },
      );
      _isAllowed = allowed;
    } catch (e, stack) {
      logger.e(
        'Gagal memverifikasi role seller: $e',
        error: e,
        stackTrace: stack,
      );
      _isAllowed = false;
      await FirebaseAuth.instance.signOut();
    } finally {
      _isChecking = false;
      notifyListeners();
    }
  }
}

final _SellerAccessNotifier _sellerAccessNotifier = _SellerAccessNotifier();

String? consumeSellerRejectMessage() {
  final msg = _sellerAccessNotifier._rejectMessage;
  _sellerAccessNotifier._rejectMessage = null;
  return msg;
}

final GoRouter appRouter = GoRouter(
  initialLocation: AppRoutes.login,
  debugLogDiagnostics: true,
  navigatorKey: rootNavigatorKey,
  refreshListenable: Listenable.merge([
    RefreshStream(FirebaseAuth.instance.authStateChanges()),
    _sellerAccessNotifier,
  ]),
  redirect: (BuildContext context, GoRouterState state) {
    final User? currentUser = FirebaseAuth.instance.currentUser;
    final String location = state.matchedLocation;
    final bool isAuthRoute =
        location == AppRoutes.login || location == AppRoutes.loginOption;

    logger.i(
      '--- SELLER REDIRECT --- LoggedIn: ${currentUser != null} | Location: $location',
    );

    if (currentUser == null) {
      _sellerAccessNotifier.reset();
      return isAuthRoute ? null : AppRoutes.login;
    }

    final String uid = currentUser.uid;
    final bool? allowed = _sellerAccessNotifier.allowanceFor(uid);
    logger.i('SellerAccess for $uid -> allowed: $allowed');

    if (allowed == null) {
      if (!_sellerAccessNotifier.isCheckingFor(uid)) {
        _sellerAccessNotifier.verify(uid);
      }
      return null;
    }

    if (!allowed) {
      return isAuthRoute ? null : AppRoutes.login;
    }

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
    ...fullScreen(rootNavigatorKey: rootNavigatorKey),
    ...sellerFullScreen(rootNavigatorKey: rootNavigatorKey),
  ],
);