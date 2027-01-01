// matrixsphere/apps/shop_sphere/lib/navigations/app_router.dart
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
import 'package:matrix_sphere/navigations/telemetry_observer.dart';
import 'package:shared_core/shared_core.dart';
import 'package:shared_services/shared_services.dart';

import 'app_branches.dart';
import 'app_navigator.dart';
import 'shop_routes.dart';

final Logger logger = Logger();
final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();
final Set<String> _loggedMissingRoutes = <String>{};

class _ShopAccessNotifier extends ChangeNotifier {

  String? _checkedUid;
  bool? _isAllowed;
  bool _isChecking = false;
  String? _rejectMessage;

  bool? allowanceFor(String uid) => _checkedUid == uid ? _isAllowed : null;
  bool isCheckingFor(String uid) => _isChecking && _checkedUid == uid;
  String? get rejectMessage => _rejectMessage;

  void reset({bool clearRejectMessage = false}) {
    final hadState =
        _checkedUid != null ||
        _isAllowed != null ||
        _isChecking ||
        (clearRejectMessage && _rejectMessage != null);
    _checkedUid = null;
    _isAllowed = null;
    _isChecking = false;
    if (clearRejectMessage) {
      _rejectMessage = null;
    }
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
      final user = FirebaseAuth.instance.currentUser;
      if (user == null || user.uid != targetUid) return;

      // Seluruh verifikasi keanggotaan Shop Sphere dipusatkan di node `users/$uid`
      // (bukan node terpisah `shop_sphere/$uid` ataupun hanya custom claims).
      final userMap = await rtdbService.getMap('users/$targetUid');

      const blockedStatuses = <String>{
        'blocked',
        'suspended',
        'revoked',
        'inactive',
        'banned',
      };
      const allowedRoles = <String>{
        'pembeli',
        'buyer',
        'customer',
        'member',
        'user',
        'shop',
        'seller',
        'merchant',
        'shop_owner',
        'shop_admin',
        'admin',
      };

      bool allowed = false;
      if (userMap == null || userMap.isEmpty) {
        _rejectMessage = 'Akun belum terdaftar di path users/$targetUid.';
      } else {
        final status = (userMap['status'] ?? '').toString().trim().toLowerCase();
        final isBlocked =
            userMap['isMatrixBlocked'] == true ||
            userMap['isActive'] == false ||
            blockedStatuses.contains(status);

        if (isBlocked) {
          _rejectMessage = 'Akun ini sedang dinonaktifkan atau diblokir.';
        } else {
          final role = (userMap['role'] ?? userMap['userRole'] ?? '')
              .toString()
              .trim()
              .toLowerCase();
          final primaryShopId = (userMap['primaryShopId'] ?? '')
              .toString()
              .trim();

          allowed =
              status == 'buyer' ||
              userMap['hasShopAccount'] == true ||
              userMap['isShopMember'] == true ||
              userMap['isShopRegistered'] == true ||
              allowedRoles.contains(role) ||
              primaryShopId.isNotEmpty;

          if (!allowed) {
            _rejectMessage = 'Akun ini belum terdaftar sebagai pengguna Shop Sphere.';
          }
        }
      }

      if (_checkedUid != targetUid) return;
      _isAllowed = allowed;

      if (!allowed) {
        if (_isShopRegistrationInProgress || user.isAnonymous) {
          notifyListeners();
          return;
        }
        logger.w('Akses toko ditolak untuk $targetUid: $_rejectMessage');
        notifyListeners();
        await _signOutRejectedSession();
      } else {
        final rawRole = (userMap?['role'] ?? userMap?['userRole'] ?? '')
            .toString()
            .trim()
            .toLowerCase();
        final telemetryRole = user.isAnonymous
            ? 'guest'
            : (rawRole.isNotEmpty ? rawRole : 'buyer');
        unawaited(
          UnifiedService.instance
              .setUserIdentifier(targetUid)
              .catchError((_) {}),
        );
        unawaited(
          UnifiedService.instance
              .setUserContext(
                appKey: MatrixAppSource.shopSphere.key,
                appLabel: MatrixAppSource.shopSphere.label,
                uid: targetUid,
                role: telemetryRole,
              )
              .catchError((_) {}),
        );
      }
    } catch (e, stack) {
      if (_checkedUid != targetUid) return;
      final isAnon = FirebaseAuth.instance.currentUser?.isAnonymous == true;
      if (_isShopRegistrationInProgress || isAnon) return;
      logger.e(
        'Gagal memverifikasi akses toko: $e',
        error: e,
        stackTrace: stack,
      );
      _rejectMessage =
          'Gagal memverifikasi akses akun. Silakan coba masuk kembali.';
      _isAllowed = false;
      notifyListeners();
      await _signOutRejectedSession();
    } finally {
      if (_checkedUid == targetUid) {
        _isChecking = false;
      }
      notifyListeners();
    }
  }

  Future<void> _signOutRejectedSession() async {
    try {
      matrixSessionAuth.signOutSession();
      await FirebaseAuth.instance.signOut();
    } catch (e, stack) {
      logger.e(
        'Gagal keluar dari sesi yang ditolak: $e',
        error: e,
        stackTrace: stack,
      );
    }
  }
}

final _ShopAccessNotifier _shopAccessNotifier = _ShopAccessNotifier();

String? consumeShopRejectMessage() {
  final msg = _shopAccessNotifier._rejectMessage;
  _shopAccessNotifier._rejectMessage = null;
  return msg;
}

bool _isShopRegistrationInProgress = false;

/// Penanda agar router tidak memverifikasi/signOut user baru di tengah proses
/// pendaftaran (`createUserWithEmailAndPassword` -> tulis `users/$uid`).
void setShopRegistrationInProgress(bool value) {
  _isShopRegistrationInProgress = value;
}

/// Memverifikasi profil tamu setelah `GuestUserScreen` menulis `users/$uid`
/// agar navigasi ke `AppRoutes.home` tidak memantul ke `loginOption`.
Future<bool> confirmShopGuestAccess(String uid) async {
  await _shopAccessNotifier.verify(uid, forceRefresh: true);
  return _shopAccessNotifier.allowanceFor(uid) == true;
}

final GoRouter appRouter = GoRouter(
  initialLocation: AppRoutes.loginOption,
  debugLogDiagnostics: true,
  navigatorKey: rootNavigatorKey,
  observers: <NavigatorObserver>[TelemetryObserver()],
  refreshListenable: Listenable.merge([
    RefreshStream(FirebaseAuth.instance.authStateChanges()),
    _shopAccessNotifier,
    matrixSessionAuth,
  ]),
  redirect: (BuildContext context, GoRouterState state) {
    final User? currentUser = FirebaseAuth.instance.currentUser;
    if (state.uri.scheme == 'shopsphere' &&
        (state.uri.host == 'user-registration' ||
            state.uri.path == AppRoutes.userRegistration)) {
      return AppRoutes.userRegistration;
    }
    final String location = state.uri.path.isNotEmpty
        ? state.uri.path
        : state.matchedLocation;
    final bool isRegistrationRoute =
        location == AppRoutes.userRegistration ||
        location == AppRoutes.guestUser ||
        state.matchedLocation == AppRoutes.userRegistration ||
        state.matchedLocation == AppRoutes.guestUser ||
        _isShopRegistrationInProgress;
    final bool isAuthRoute =
        location == AppRoutes.login ||
        location == AppRoutes.loginOption ||
        location == AppRoutes.forgotPassword ||
        location == AppRoutes.verifyEmail ||
        isRegistrationRoute;

    logger.i(
      '--- SHOP REDIRECT --- LoggedIn: ${currentUser != null} | '
      'Location: $location | Registering: $_isShopRegistrationInProgress',
    );

    if (currentUser == null) {
      _shopAccessNotifier.reset();
      return isAuthRoute ? null : AppRoutes.loginOption;
    }

    if (isRegistrationRoute) {
      return null;
    }

    if (currentUser.isAnonymous && isAuthRoute) {
      return null;
    }

    final String uid = currentUser.uid;
    final bool? allowed = _shopAccessNotifier.allowanceFor(uid);
    logger.i('ShopAccess for $uid -> allowed: $allowed');

    if (allowed == null) {
      if (!_shopAccessNotifier.isCheckingFor(uid)) {
        unawaited(_shopAccessNotifier.verify(uid));
      }
      return isAuthRoute ? null : AppRoutes.loginOption;
    }

    if (!allowed) {
      if (currentUser.isAnonymous) {
        return isAuthRoute ? null : AppRoutes.loginOption;
      }
      return isAuthRoute ? null : AppRoutes.login;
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
      appSource: MatrixAppSource.shopSphere,
      portalLabel: 'Shop Sphere',
      onGuestProgressChanged: setShopRegistrationInProgress,
      onGuestReady: (context, user) async {
        await confirmShopGuestAccess(user.uid);
        if (context.mounted) {
          context.go(AppRoutes.home);
        }
      },
      consumeRejectMessage: consumeShopRejectMessage,
      rejectMessageListenable: _shopAccessNotifier,
    ),
    shellRoute(
      shellBuilder: (context, state, navigationShell) {
        return AppNavigator(navigationShell: navigationShell);
      },
      branches: appBranches,
    ),
    ...fullScreenRoutes(
      rootNavigatorKey: rootNavigatorKey,
      appSource: MatrixAppSource.shopSphere,
    ),
    ...shopRoutes(rootNavigatorKey: rootNavigatorKey),
  ],
);