import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix_sphere/navigations/app_routes.dart';
import 'package:shared_services/shared_services.dart';

/// Konteks peran pengguna di Client Connect.
enum ClientAccessRole { unauthenticated, buyer, sellerStaff }

/// Snapshot sesi & status kepemilikan akun Shop Sphere (`shopUid`)
/// untuk mengakses fitur terproteksi di Client Connect.
class ClientRoleSession {
  const ClientRoleSession({
    this.uid,
    this.shopUid,
    this.role = ClientAccessRole.unauthenticated,
    this.shopId,
    this.email,
    this.isShopRegistered = false,
    this.isLoggedInWithShopSphere = false,
    this.isMatrixStaff = false,
    this.sellerCompanyName,
    this.sellerRoleLabel,
    this.sellerStoreCode,
    this.brandLogoUrl,
    this.brandBannerUrl,
    this.deniedReason,
  });

  final String? uid;
  final String? shopUid;
  final ClientAccessRole role;
  final String? shopId;
  final String? email;
  final bool isShopRegistered;
  final bool isLoggedInWithShopSphere;
  final bool isMatrixStaff;
  final String? sellerCompanyName;
  final String? sellerRoleLabel;
  final String? sellerStoreCode;
  final String? brandLogoUrl;
  final String? brandBannerUrl;
  final String? deniedReason;

  bool get isAuthenticated => uid != null && uid!.trim().isNotEmpty;

  bool get hasValidShopUid =>
      shopUid != null && shopUid!.trim().isNotEmpty;

  /// Syarat wajib akses akun Client Connect:
  /// 1. Login dengan Firebase Auth UID
  /// 2. Sudah terdaftar sebagai akun Shop Sphere (memiliki `shopUid` valid)
  bool get canAccessClientConnect =>
      isAuthenticated &&
      isLoggedInWithShopSphere &&
      isShopRegistered &&
      hasValidShopUid;

  bool get isSellerStaff =>
      canAccessClientConnect &&
      role == ClientAccessRole.sellerStaff &&
      ((shopId != null && shopId!.trim().isNotEmpty) ||
          (sellerCompanyName != null && sellerCompanyName!.trim().isNotEmpty));
}

/// Provider sesi aktif & guard akses GoRouter untuk Client Connect.
///
/// Seluruh akses fitur & rute aplikasi mewajibkan login dengan akun UID /
/// akun Shop Sphere (`shopUid`) yang terdaftar dan aktif.
class ClientRoleGuard extends ChangeNotifier {
  ClientRoleGuard._();

  static final ClientRoleGuard instance = ClientRoleGuard._();

  ClientRoleSession _session = const ClientRoleSession();
  bool _isSyncing = false;
  String? _syncedUid;
  String? _pendingSyncUid;

  ClientRoleSession get session => _session;
  bool get isSyncing => _isSyncing;
  String? get syncedUid => _syncedUid;

  /// Guard aktif secara default (wajib login menggunakan akun Shop Sphere).
  bool bypassAuthForHome = false;

  /// Rute tujuan bila user belum login / belum memiliki akun Shop Sphere.
  String unregisteredRedirectPath = AppRoutes.loginOption;

  bool _matchesPrefix(String path, Set<String> routes) {
    for (final route in routes) {
      if (path == route || path.startsWith('$route/')) {
        return true;
      }
    }
    return false;
  }

  /// Rute publik yang boleh diakses sebelum login.
  static const Set<String> publicPaths = <String>{
    AppRoutes.loginOption,
    AppRoutes.login,
    AppRoutes.guestUser,
    AppRoutes.userRegistration,
    AppRoutes.shopRegistration,
    AppRoutes.forgotPassword,
    AppRoutes.verifyEmail,
    AppRoutes.companyProfile,
  };

  /// Rute yang hanya boleh diakses jika `uid` adalah pekerja/staf seller.
  static const Set<String> sellerOnlyPaths = <String>{
    '/seller-company',
    '/seller-portal',
  };

  void updateSession(ClientRoleSession next) {
    if (_isSameSession(_session, next)) return;
    _session = next;
    notifyListeners();
  }

  void clearSession() {
    _syncedUid = null;
    _pendingSyncUid = null;
    _isSyncing = false;

    if (!_session.isAuthenticated &&
        _session.role == ClientAccessRole.unauthenticated) {
      return;
    }

    _session = const ClientRoleSession(
      deniedReason: 'Silakan login menggunakan akun Shop Sphere.',
    );
    notifyListeners();
  }

  void _setSyncing({required bool value, String? pendingUid}) {
    if (_isSyncing == value && _pendingSyncUid == pendingUid) return;
    _isSyncing = value;
    _pendingSyncUid = pendingUid;
    notifyListeners();
  }

  void _completeSync({
    required String uid,
    required ClientRoleSession next,
  }) {
    _syncedUid = uid;
    _isSyncing = false;
    _pendingSyncUid = null;
    _session = next;
    notifyListeners();
  }

  bool _isSameSession(ClientRoleSession a, ClientRoleSession b) {
    return a.uid == b.uid &&
        a.shopUid == b.shopUid &&
        a.role == b.role &&
        a.shopId == b.shopId &&
        a.email == b.email &&
        a.isShopRegistered == b.isShopRegistered &&
        a.isLoggedInWithShopSphere == b.isLoggedInWithShopSphere &&
        a.isMatrixStaff == b.isMatrixStaff &&
        a.sellerCompanyName == b.sellerCompanyName &&
        a.sellerRoleLabel == b.sellerRoleLabel &&
        a.sellerStoreCode == b.sellerStoreCode &&
        a.brandLogoUrl == b.brandLogoUrl &&
        a.brandBannerUrl == b.brandBannerUrl &&
        a.deniedReason == b.deniedReason;
  }

  /// Dipakai langsung pada `GoRouter.redirect`.
  String? redirect(BuildContext context, GoRouterState state) {
    if (bypassAuthForHome) return null;

    final path = state.uri.path;
    final isPublic = _matchesPrefix(path, publicPaths);
    final isSellerRoute = _matchesPrefix(path, sellerOnlyPaths);

    final User? currentUser = FirebaseAuth.instance.currentUser;
    final String currentUid = currentUser?.uid.trim() ?? '';

    // 1. Belum login: hanya boleh akses rute publik/auth, selain itu ke loginOption.
    if (currentUid.isEmpty) {
      if (_session.isAuthenticated) {
        clearSession();
      }
      return isPublic ? null : AppRoutes.loginOption;
    }

    // 1b. Sesi tamu (anonymous) tetap boleh berada di halaman auth / publik
    // untuk telemetri atau upgrade akun tanpa langsung diarahkan ke Home.
    if (currentUser != null && currentUser.isAnonymous) {
      return isPublic ? null : AppRoutes.loginOption;
    }

    // 2. Pastikan sesi guard sudah disinkronkan dari RTDB untuk UID aktif.
    if (_syncedUid != currentUid) {
      if (!_isSyncing || _pendingSyncUid != currentUid) {
        unawaited(syncFromUid(currentUid));
      }
      return null;
    }

    if (_isSyncing) {
      return null;
    }

    // 3. Wajib memiliki akun UID / akun Shop Sphere (`shopUid`) yang terdaftar.
    if (!_session.canAccessClientConnect) {
      return isPublic ? null : unregisteredRedirectPath;
    }

    // 4. Jika sudah lolos dan masih di halaman login / loginOption, ke Home.
    if (path == AppRoutes.loginOption || path == AppRoutes.login) {
      return AppRoutes.home;
    }

    // 5. Rute khusus staf seller.
    if (isSellerRoute && !_session.isSellerStaff) {
      return AppRoutes.home;
    }

    return null;
  }
}

extension ClientRoleGuardSync on ClientRoleGuard {
  /// Memeriksa secara langsung apakah [uid] memiliki akun UID / Shop Sphere
  /// yang valid untuk menggunakan Client Connect.
  Future<bool> checkCanAccessClient(String? uid) async {
    await syncFromUid(uid);
    return session.canAccessClientConnect;
  }

  Future<void> syncFromUid(String? uid, {bool? bypassAuth}) async {
    if (bypassAuth != null) {
      bypassAuthForHome = bypassAuth;
    }

    final cleanUid = uid?.trim() ?? '';
    if (cleanUid.isEmpty) {
      matrixSessionAuth.signOutSession();
      clearSession();
      return;
    }

    _setSyncing(value: true, pendingUid: cleanUid);

    try {
      final profile = await UnifiedService.instance.readUserByShopUid(cleanUid);
      final currentUser = FirebaseAuth.instance.currentUser;

      final session = _mapToSession(
        uid: cleanUid,
        userMap: profile,
        authEmail: currentUser?.email,
      );

      _completeSync(uid: cleanUid, next: session);

      if (session.canAccessClientConnect) {
        matrixSessionAuth.bindIdentity(
          shopUid: session.shopUid!,
          email: session.email ?? currentUser?.email,
          shopId: session.shopId,
        );
      } else {
        matrixSessionAuth.signOutSession();
      }

      await UnifiedService.instance.setUserIdentifier(cleanUid);
      await UnifiedService.instance.setUserContext(
        appKey: MatrixAppSource.clientConnect.key,
        appLabel: MatrixAppSource.clientConnect.label,
        uid: cleanUid,
        role: session.role.name,
      );
    } catch (e) {
      _completeSync(
        uid: cleanUid,
        next: ClientRoleSession(
          uid: cleanUid,
          role: ClientAccessRole.unauthenticated,
          deniedReason: 'Gagal memverifikasi akun Shop Sphere: $e',
        ),
      );
    }
  }

  String? _readNonEmpty(Object? raw) {
    if (raw == null) return null;
    final value = raw.toString().trim();
    return value.isEmpty ? null : value;
  }

  ClientRoleSession _mapToSession({
    required String uid,
    required Map<String, dynamic>? userMap,
    String? authEmail,
  }) {
    const blockedStatuses = <String>{
      'blocked',
      'suspended',
      'revoked',
      'inactive',
      'banned',
    };
    const allowedShopRoles = <String>{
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

    final bindings = ShopSphereBindings.fromMap(
      shopUid: uid,
      userMap: userMap,
    );

    final rawBindings = userMap?['bindings'] is Map
        ? Map<String, dynamic>.from(userMap!['bindings'] as Map)
        : const <String, dynamic>{};

    final rawShopSphereInUser = userMap?['shopSphere'] is Map
        ? Map<String, dynamic>.from(userMap!['shopSphere'] as Map)
        : const <String, dynamic>{};

    final rawRoles = userMap?['roles'] is Map
        ? Map<String, dynamic>.from(userMap!['roles'] as Map)
        : const <String, dynamic>{};

    final userStatus = _readNonEmpty(userMap?['status'])?.toLowerCase();
    final isBlocked =
        userMap?['isMatrixBlocked'] == true ||
        userMap?['isActive'] == false ||
        (userStatus != null && blockedStatuses.contains(userStatus));

    if (isBlocked) {
      return ClientRoleSession(
        uid: uid,
        email: bindings.email ?? authEmail,
        role: ClientAccessRole.unauthenticated,
        deniedReason:
            'Akun UID ($uid) sedang dinonaktifkan atau diblokir. '
            'Silakan hubungi administrator.',
      );
    }

    final rawRole = (userMap?['role'] ?? userMap?['userRole'] ?? '')
        .toString()
        .trim()
        .toLowerCase();

    final explicitShopUid =
        _readNonEmpty(rawBindings['shopUid']) ??
        _readNonEmpty(userMap?['shopUid']) ??
        _readNonEmpty(rawShopSphereInUser['shopUid']);

    final hasShopSphereFlag =
        userStatus == 'buyer' ||
        rawRoles['isBuyer'] == true ||
        userMap?['hasShopAccount'] == true ||
        userMap?['isShopMember'] == true ||
        userMap?['isShopRegistered'] == true ||
        userMap?['shopSphereRegistered'] == true ||
        rawRoles['isShopMember'] == true ||
        rawRoles['isSeller'] == true ||
        allowedShopRoles.contains(rawRole) ||
        rawShopSphereInUser.isNotEmpty;

    final resolvedShopId =
        _readNonEmpty(userMap?['primaryShopId']) ??
        _readNonEmpty(bindings.shopId) ??
        _readNonEmpty(userMap?['shopId']);

    final isShopRegistered =
        explicitShopUid != null ||
        hasShopSphereFlag ||
        resolvedShopId != null;

    final resolvedShopUid =
        explicitShopUid ?? (isShopRegistered ? uid : null);

    final activeSessionShopUid = _readNonEmpty(matrixSessionAuth.shopUid);
    final matchesSessionShopUid =
        activeSessionShopUid == null ||
        activeSessionShopUid == uid ||
        activeSessionShopUid == resolvedShopUid;

    final isLoggedInWithShopSphere =
        isShopRegistered &&
        resolvedShopUid != null &&
        matchesSessionShopUid;

    if (!isShopRegistered || !isLoggedInWithShopSphere) {
      return ClientRoleSession(
        uid: uid,
        email: bindings.email ?? authEmail,
        role: ClientAccessRole.unauthenticated,
        deniedReason:
            'Akun UID ($uid) belum terdaftar sebagai akun Shop Sphere. '
            'Silakan daftar atau gunakan akun Shop Sphere yang terdaftar.',
      );
    }

    final sellerMap = userMap?['sellerStaff'] is Map
        ? Map<String, dynamic>.from(userMap!['sellerStaff'] as Map)
        : userMap?['sellerCompany'] is Map
        ? Map<String, dynamic>.from(userMap!['sellerCompany'] as Map)
        : const <String, dynamic>{};

    final companyName =
        _readNonEmpty(sellerMap['companyName']) ??
        _readNonEmpty(sellerMap['name']) ??
        _readNonEmpty(userMap?['sellerCompanyName']);

    final isSeller =
        rawRole == 'seller_staff' ||
        rawRole == 'seller' ||
        rawRoles['isSeller'] == true ||
        userMap?['isSellerStaff'] == true ||
        companyName != null;

    return ClientRoleSession(
      uid: uid,
      shopUid: resolvedShopUid,
      email: bindings.email ?? authEmail,
      role: isSeller ? ClientAccessRole.sellerStaff : ClientAccessRole.buyer,
      shopId: resolvedShopId,
      isShopRegistered: true,
      isLoggedInWithShopSphere: true,
      isMatrixStaff: bindings.hasMatrixAccess,
      sellerCompanyName: companyName,
      sellerRoleLabel:
          _readNonEmpty(sellerMap['roleLabel']) ??
          _readNonEmpty(userMap?['sellerRoleLabel']) ??
          'Seller',
      sellerStoreCode:
          _readNonEmpty(sellerMap['storeCode']) ??
          _readNonEmpty(userMap?['sellerStoreCode']),
    );
  }
}
