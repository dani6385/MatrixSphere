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
  SellerAccessResult? _lastResult;
  bool _isChecking = false;
  String? _rejectMessage;

  _SellerAccessNotifier({SellerRoleGuard? guard})
    : _guard = guard ?? SellerRoleGuard();

  bool? allowanceFor(String uid) => _checkedUid == uid ? _isAllowed : null;
  SellerAccessResult? resultFor(String uid) =>
      _checkedUid == uid ? _lastResult : null;
  bool isCheckingFor(String uid) => _isChecking && _checkedUid == uid;
  String? get rejectMessage => _rejectMessage;

  void reset() {
    final hadState =
        _checkedUid != null ||
        _isAllowed != null ||
        _lastResult != null ||
        _isChecking ||
        _rejectMessage != null;
    _checkedUid = null;
    _isAllowed = null;
    _lastResult = null;
    _isChecking = false;
    _rejectMessage = null;
    if (hadState) notifyListeners();
  }

  Future<void> verify(String uid, {bool forceRefresh = false}) async {
    if (_isChecking && _checkedUid == uid) return;
    if (!forceRefresh && _checkedUid == uid && _isAllowed != null) return;

    _isChecking = true;
    _checkedUid = uid;
    _rejectMessage = null;

    try {
      final result = await _guard.evaluateSellerAccess(
        signOutOnReject:
            false, // Pertahankan sesi agar bisa pantau approval di Home
        onRejected: (msg) {
          _rejectMessage = msg;
          logger.w('Status Seller Sphere untuk $uid: $msg');
        },
      );
      _lastResult = result;
      _isAllowed = result.isAllowed;
    } catch (e, stack) {
      logger.e(
        'Gagal memverifikasi role seller: $e',
        error: e,
        stackTrace: stack,
      );
      _lastResult = null;
      _isAllowed = false;
    } finally {
      _isChecking = false;
      notifyListeners();
    }
  }
}

final _SellerAccessNotifier _sellerAccessNotifier = _SellerAccessNotifier();

/// Panggil dari Home / Drawer jika ingin mengecek ulang status approval MatrixSphere.
Future<void> refreshSellerAccessStatus() async {
  final uid = FirebaseAuth.instance.currentUser?.uid;
  if (uid != null) {
    await _sellerAccessNotifier.verify(uid, forceRefresh: true);
  }
}

SellerAccessResult? get currentSellerAccessResult {
  final uid = FirebaseAuth.instance.currentUser?.uid;
  if (uid == null) return null;
  return _sellerAccessNotifier.resultFor(uid);
}

String? consumeSellerRejectMessage() {
  final msg = _sellerAccessNotifier._rejectMessage;
  _sellerAccessNotifier._rejectMessage = null;
  return msg;
}

bool _isPublicRoute(String location) {
  return location == AppRoutes.home ||
      location == AppRoutes.login ||
      location == AppRoutes.loginOption ||
      location == '/auth/shopId/register' ||
      location.startsWith('/auth/');
}

bool _isAuthOnlyRoute(String location) {
  return location == AppRoutes.login ||
      location == AppRoutes.loginOption ||
      location == '/auth/shopId/register';
}

final GoRouter appRouter = GoRouter(
  initialLocation: AppRoutes.home,
  debugLogDiagnostics: true,
  navigatorKey: rootNavigatorKey,
  refreshListenable: Listenable.merge([
    RefreshStream(FirebaseAuth.instance.authStateChanges()),
    _sellerAccessNotifier,
  ]),
  redirect: (BuildContext context, GoRouterState state) {
    final User? currentUser = FirebaseAuth.instance.currentUser;
    final String location = state.matchedLocation;
    final bool isPublic = _isPublicRoute(location);
    final bool isAuthPage = _isAuthOnlyRoute(location);

    logger.i(
      '--- SELLER REDIRECT --- LoggedIn: ${currentUser != null} | Location: $location',
    );

    // 1. Belum login (pengunjung / user dari Shop Sphere):
    //    Bebas masuk ke Home, Login, dan Daftar Toko tanpa dipaksa login dulu.
    if (currentUser == null || currentUser.isAnonymous) {
      _sellerAccessNotifier.reset();
      return isPublic ? null : AppRoutes.home;
    }

    final String uid = currentUser.uid;
    final bool? allowed = _sellerAccessNotifier.allowanceFor(uid);
    logger.i('SellerAccess for $uid -> allowed: $allowed');

    // 2. Sudah login, tetapi halaman login/registrasi toko tidak perlu dibuka lagi -> arahkan ke Home
    if (isAuthPage) {
      return AppRoutes.home;
    }

    // 3. Evaluasi status approval MatrixSphere & pekerja toko (async tanpa memblokir Home)
    if (allowed == null) {
      if (!_sellerAccessNotifier.isCheckingFor(uid)) {
        _sellerAccessNotifier.verify(uid);
      }
      return location == AppRoutes.home ? null : AppRoutes.home;
    }

    // 4. Jika belum di-approve MatrixSphere (misal masih pending),
    //    tetap izinkan berada di Home untuk memantau status approvalnya.
    if (!allowed) {
      return location == AppRoutes.home ? null : AppRoutes.home;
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
