// matrixsphere/lib/navigations/app_router.dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:logger/logger.dart';
import 'package:matrix_sphere/navigations/context_navigation.dart';
import 'package:matrix_sphere/navigations/matrix_role_guard.dart';
//import 'package:shared_services/shared_services.dart';
import 'app_branches.dart';
import 'app_navigator.dart';
import 'app_routes.dart';
import 'fullscreen_routes.dart';
import 'auth_routes.dart';
import 'refresh_stream.dart';
import 'shell_route.dart';
//import 'matrix_role_guard.dart';

/// Logger global untuk memantau alur navigasi dan redirect di terminal.
final Logger logger = Logger();

/// Kunci global untuk navigator utama (root).
/// Dibuat publik (tanpa garis bawah) agar bisa dipakai oleh rute fullscreen
/// seperti ShopProfileScreen melalui `parentNavigatorKey: rootNavigatorKey`.
final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();

class _MatrixAccessNotifier extends ChangeNotifier {
  final MatrixRoleGuard _guard;

  String? _checkedUid;
  bool? _isAllowed;
  bool _isChecking = false;
  String? _rejectMessage;

  _MatrixAccessNotifier({MatrixRoleGuard? guard})
    : _guard = guard ?? MatrixRoleGuard();

  bool? allowanceFor(String uid) => _checkedUid == uid ? _isAllowed : null;
  String? get rejectMessage => _rejectMessage;

  void reset() {
    final hadState = _checkedUid != null || _isAllowed != null || _isChecking;
    _checkedUid = null;
    _isAllowed = null;
    _isChecking = false;
    if (hadState) notifyListeners();
  }

  Future<void> verify(String uid) async {
    if (_isChecking && _checkedUid == uid) return;
    _isChecking = true;
    _checkedUid = uid;
    _rejectMessage = null;

    try {
      final allowed = await _guard.verifyMatrixAccess(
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

final _MatrixAccessNotifier _matrixAccessNotifier = _MatrixAccessNotifier();

/// Notifier publik opsional jika halaman Login ingin membaca alasan penolakan.
String? consumeSellerRejectMessage() {
  final msg = _matrixAccessNotifier._rejectMessage;
  _matrixAccessNotifier._rejectMessage = null;
  return msg;
}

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
  refreshListenable: RefreshStream(FirebaseAuth.instance.authStateChanges()),
  //observers: [analyticsService.observer],

  // Pengecekan akses otomatis setiap kali rute berubah atau status auth berubah
  redirect: (BuildContext context, GoRouterState state) {
    final bool loggedIn = FirebaseAuth.instance.currentUser != null;
    final String location = state.matchedLocation;
    final bool isLoggingIn = location == AppRoutes.login;
    final user = FirebaseAuth.instance.currentUser;
    final isGoingToLogin =
        state.matchedLocation == AppRoutes.login ||
        state.matchedLocation == AppRoutes.loginOption;
    logger.i(
      '--- REDIRECT CHECK --- LoggedIn: $loggedIn | Location: ${state.matchedLocation}',
    );

    // Jika belum login dan mencoba membuka halaman selain login -> arahkan ke login
    if (!loggedIn) {
      return AppRoutes.login;
    }

    // Jika sudah login tapi masih berada di halaman login -> arahkan ke home
    if (isLoggingIn) {
      return AppRoutes.home;
    }

    // Biarkan navigasi berjalan normal
    if (user == null && !isGoingToLogin) {
      return AppRoutes.login;
    }
    if (user != null && isGoingToLogin) {
      return AppRoutes.home;
    }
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
  ],
);
