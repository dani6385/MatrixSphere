// shop_sphere/lib/navigations/app_router.dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:logger/logger.dart';
import 'app_branches.dart';
//import 'package:matrix_sphere/navigations/app_navigator.dart';
import 'package:matrix_sphere/navigations/app_routes.dart';
import 'auth_routes.dart';
import 'package:matrix_sphere/navigations/context_navigation.dart';
import 'package:matrix_sphere/navigations/fullscreen_routes.dart';
import 'package:matrix_sphere/navigations/refresh_stream.dart';
import 'package:matrix_sphere/navigations/shell_route.dart';
import 'shop_bottom_navbar.dart';
import 'shop_fullscreen_routes.dart';
import 'shop_role_guard.dart';

/// Logger global untuk memantau alur navigasi dan redirect di terminal..
final Logger logger = Logger();

/// Kunci global untuk navigator utama (root).
final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();

class _ShopAccessNotifier extends ChangeNotifier {
  final ShopRoleGuard _guard;

  String? _checkedUid;
  bool? _isAllowed;
  bool _isChecking = false;
  String? _rejectMessage;

  _ShopAccessNotifier({ShopRoleGuard? guard})
    : _guard = guard ?? ShopRoleGuard();

  bool? allowanceFor(String uid) => _checkedUid == uid ? _isAllowed : null;
  bool isCheckingFor(String uid) => _isChecking && _checkedUid == uid;
  String? get rejectMessage => _rejectMessage;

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

  Future<void> verify(String uid) async {
    if (_isChecking && _checkedUid == uid) return;
    _isChecking = true;
    _checkedUid = uid;
    _rejectMessage = null;

    try {
      final allowed = await _guard.verifyShopAccess(
        onRejected: (msg) {
          _rejectMessage = msg;
          logger.w('Akses toko ditolak untuk $uid: $msg');
        },
      );
      _isAllowed = allowed;
    } catch (e, stack) {
      logger.e(
        'Gagal memverifikasi akses toko: $e',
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

final _ShopAccessNotifier _shopAccessNotifier = _ShopAccessNotifier();

/// Notifier publik opsional jika halaman Login ingin membaca alasan penolakan.
String? consumeShopRejectMessage() {
  final msg = _shopAccessNotifier._rejectMessage;
  _shopAccessNotifier._rejectMessage = null;
  return msg;
}

/// Konfigurasi utama GoRouter untuk aplikasi Shop Sphere.
/// Konfigurasi utama GoRouter untuk aplikasi Shop Sphere.
final GoRouter appRouter = GoRouter(
  initialLocation: AppRoutes.home,
  debugLogDiagnostics: true,
  navigatorKey: rootNavigatorKey,
  refreshListenable: RefreshStream(FirebaseAuth.instance.authStateChanges()),

  redirect: (BuildContext context, GoRouterState state) {
    final User? currentUser = FirebaseAuth.instance.currentUser;
    final bool loggedIn = currentUser != null;
    final String location = state.matchedLocation;
    final bool isAuthRoute =
        location == AppRoutes.login || location == AppRoutes.userRegistration;
    final user = FirebaseAuth.instance.currentUser;
    final isGoingToLogin =
        state.matchedLocation == AppRoutes.login ||
        state.matchedLocation == AppRoutes.loginOption;

    logger.i(
      '--- REDIRECT CHECK --- LoggedIn: $loggedIn | Location: $location',
    );

    if (!loggedIn) {
      _shopAccessNotifier.reset();
      // Non-user tetap diizinkan membuka home / rute publik, kecuali rute auth tetap aman
      return null;
    }

    final String uid = currentUser.uid;
    final bool? allowed = _shopAccessNotifier.allowanceFor(uid);
    logger.i('ShopAccess for $uid -> allowed: $allowed');

    if (allowed == null) {
      if (!_shopAccessNotifier.isCheckingFor(uid)) {
        _shopAccessNotifier.verify(uid);
      }
      return null;
    }

    // Jika sudah login dan sedang di halaman login/register, lempar ke home
    if (isAuthRoute) {
      return AppRoutes.home;
    }
    if (user == null && !isGoingToLogin) {
      return AppRoutes.login;
    }
    if (user != null && isGoingToLogin) {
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
        final int currentIndex = navigationShell.currentIndex;
        return ShopBottomNavbar(
          navigationShell: navigationShell,
          currentIndex: currentIndex,
          onTap: (int p1) {
            navigationShell.goBranch(p1);
          },
        );
      },
      branches: appBranches,
    ),

    ...fullScreen(rootNavigatorKey: rootNavigatorKey),
    ...shopFullScreen(rootNavigatorKey: rootNavigatorKey),
  ],
);
