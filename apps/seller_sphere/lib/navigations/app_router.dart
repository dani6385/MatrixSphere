// matrixsphere/apps/seller_sphere/lib/navigations/app_router.dart
import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:logger/logger.dart';
import 'package:matrix_sphere/navigations/app_navigator.dart';
import 'package:matrix_sphere/navigations/app_routes.dart';
import 'package:matrix_sphere/navigations/context_navigation.dart';
import 'package:matrix_sphere/navigations/fullscreen_routes.dart';
import 'package:matrix_sphere/navigations/refresh_stream.dart';
import 'package:matrix_sphere/navigations/shell_route.dart';
import 'package:seller_sphere/navigations/app_branches.dart';
import 'package:seller_sphere/navigations/auth_routes.dart';
import 'package:seller_sphere/navigations/seller_role_guard.dart';
import 'package:seller_sphere/navigations/seller_routes.dart';
import 'package:shared_services/shared_services.dart';

final Logger logger = Logger();

/// Kunci global untuk navigator utama (root).
/// Dibuat publik (tanpa garis bawah) agar bisa dipakai oleh rute fullscreen
/// seperti ShopProfileScreen melalui `parentNavigatorKey: rootNavigatorKey`.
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
  bool get isChecking => _isChecking;

  void reset() {
    final hadState = _checkedUid != null || _isAllowed != null || _isChecking;
    _checkedUid = null;
    _isAllowed = null;
    _isChecking = false;
    if (hadState) notifyListeners();
  }

  Future<void> verifyUid(String uid) async {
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
      if (!allowed && FirebaseAuth.instance.currentUser?.uid == uid) {
        await FirebaseAuth.instance.signOut();
      }
    } catch (e, stack) {
      logger.e(
        'Gagal memverifikasi role seller: $e',
        error: e,
        stackTrace: stack,
      );
      _rejectMessage = 'Terjadi kesalahan saat memverifikasi status akun.';
      _isAllowed = false;
      if (FirebaseAuth.instance.currentUser?.uid == uid) {
        await FirebaseAuth.instance.signOut();
      }
    } finally {
      _isChecking = false;
      notifyListeners();
    }
  }
}

final _SellerAccessNotifier _sellerAccessNotifier = _SellerAccessNotifier();

/// Notifier publik opsional jika halaman Login ingin membaca alasan penolakan.
String? consumeSellerRejectMessage() {
  final msg = _sellerAccessNotifier._rejectMessage;
  _sellerAccessNotifier._rejectMessage = null;
  return msg;
}

/// Menggabungkan perubahan auth Firebase dan hasil pengecekan role RTDB.
final Listenable _routerRefreshListenable = Listenable.merge([
  RefreshStream(FirebaseAuth.instance.authStateChanges()),
  _sellerAccessNotifier,
]);

/// Mendengarkan perubahan status login/logout dari FirebaseAuth
/// agar GoRouter otomatis mengevaluasi ulang fungsi `redirect`.
/*final RefreshStream _authChanges = RefreshStream(
  FirebaseAuth.instance.authStateChanges(),
);*/

/// Konfigurasi utama GoRouter untuk aplikasi Matrix Sphere.
final GoRouter appRouter = GoRouter(
  initialLocation: AppRoutes.login,
  debugLogDiagnostics: true,
  navigatorKey: rootNavigatorKey,
  refreshListenable: _routerRefreshListenable,
  observers: [analyticsService.observer],

  // Pengecekan akses otomatis setiap kali rute berubah atau status auth berubah
  redirect: (BuildContext context, GoRouterState state) {
    final user = FirebaseAuth.instance.currentUser;
    //final bool loggedIn = FirebaseAuth.instance.currentUser != null;
    final bool isLoggingIn = state.matchedLocation == AppRoutes.login;
    if (user == null) {
      _sellerAccessNotifier.reset();
      return isLoggingIn ? null : AppRoutes.login;
    }
    final bool? allowed = _sellerAccessNotifier.allowanceFor(user.uid);
    if (allowed == null) {
      unawaited(_sellerAccessNotifier.verifyUid(user.uid));
      // Tahan di halaman login selama pengecekan role berlangsung
      return isLoggingIn ? null : AppRoutes.login;
    }
    logger.i(
      '--- REDIRECT CHECK --- LoggedIn: $isLoggingIn | Location: ${state.matchedLocation}',
    );

    // Jika belum login dan mencoba membuka halaman selain login -> arahkan ke login
    if (!allowed) {
      return AppRoutes.login;
    }

    // Jika sudah login tapi masih berada di halaman login -> arahkan ke home
    if (isLoggingIn) {
      return AppRoutes.home;
    }

    // Biarkan navigasi berjalan normal
    return null;
  },

  // Tampilan cadangan jika pengguna membuka alamat path yang tidak terdaftar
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

  // Daftar seluruh rute aplikasi
  routes: [
    // 1. Rute autentikasi (Login, Register, dll.)
    ...authRoutes(rootNavigatorKey: rootNavigatorKey),

    // 2. Cangkang navigasi utama (Bottom Navbar + Drawer di AppNavigator)
    shellRoute(
      shellBuilder: (context, state, navigationShell) {
        return AppNavigator(navigationShell: navigationShell);
      },
      branches: appBranches,
    ),

    // 3. Rute layar penuh di atas rootNavigatorKey (misal: shopProfile)
    ...fullScreen(rootNavigatorKey: rootNavigatorKey),
    ...sellerRoutes(rootNavigatorKey: rootNavigatorKey),
  ],
);
