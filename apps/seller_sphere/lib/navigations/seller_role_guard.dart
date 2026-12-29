import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix_sphere/navigations/app_routes.dart';
import 'package:shared_services/shared_services.dart';

/// Konteks peran pengguna di Seller Sphere.
enum SellerAccessRole { guest, unregistered, buyer, sellerStaff }

/// Snapshot sesi & status kepemilikan akun Shop Sphere (`shopUid`)
/// untuk mengizinkan akses ke Seller Sphere.
class SellerRoleSession {
  const SellerRoleSession({
    this.uid,
    this.shopUid,
    this.role = SellerAccessRole.guest,
    this.shopId,
    this.sellerEmployeeId,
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
  final SellerAccessRole role;
  final String? shopId;
  final String? sellerEmployeeId;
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

  /// Syarat utama masuk ke Seller Sphere:
  /// 1. Sudah login (FirebaseAuth / akun Shop Sphere)
  /// 2. Sudah terdaftar di Shop Sphere
  /// 3. Memiliki `shopUid` yang valid
  bool get canAccessSellerSphere =>
      isAuthenticated &&
      isLoggedInWithShopSphere &&
      isShopRegistered &&
      hasValidShopUid;

  /// Syarat khusus rute manajemen toko/perusahaan seller.
  bool get isSellerStaff =>
      canAccessSellerSphere &&
      role == SellerAccessRole.sellerStaff &&
      ((shopId != null && shopId!.trim().isNotEmpty) ||
          (sellerEmployeeId != null && sellerEmployeeId!.trim().isNotEmpty) ||
          (sellerCompanyName != null && sellerCompanyName!.trim().isNotEmpty));
}

/// Provider sesi & guard akses GoRouter untuk Seller Sphere.
///
/// Memastikan pengguna sudah **mendaftar Shop Sphere**, memiliki **`shopUid`**,
/// dan **login menggunakan akun Shop Sphere** sebelum dapat membuka Seller Sphere.
class SellerRoleGuard extends ChangeNotifier {
  SellerRoleGuard._();

  static final SellerRoleGuard instance = SellerRoleGuard._();

  SellerRoleSession _session = const SellerRoleSession();
  bool _isSyncing = false;
  String? _syncedUid;
  String? _pendingSyncUid;

  SellerRoleSession get session => _session;
  bool get isSyncing => _isSyncing;
  String? get syncedUid => _syncedUid;

  /// Nonaktif secara default agar guard `shopUid` + login Shop Sphere aktif.
  bool bypassAuthForHome = false;

  /// Rute tujuan bila user sudah login Firebase tetapi belum terdaftar di
  /// Shop Sphere / belum memiliki `shopUid`.
  /// Saat rute `AppRoutes.shopRegistration` sudah didaftarkan di router,
  /// nilai ini dapat diarahkan ke `AppRoutes.shopRegistration`.
  String unregisteredRedirectPath = AppRoutes.loginOption;

  bool _matchesPrefix(String path, Set<String> routes) {
    for (final route in routes) {
      if (path == route || path.startsWith('$route/')) {
        return true;
      }
    }
    return false;
  }

  /// Rute yang boleh diakses sebelum login / sebagai tamu.
  /// `AppRoutes.home` dibuka untuk alur tamu; fitur/rute seller terlindungi
  /// tetap mewajibkan login akun Shop Sphere + `shopUid` valid.
  static const Set<String> publicPaths = <String>{
    AppRoutes.home,
    AppRoutes.loginOption,
    AppRoutes.login,
    AppRoutes.userRegistration,
    AppRoutes.shopRegistration,
    AppRoutes.forgotPassword,
    AppRoutes.verifyEmail,
    AppRoutes.companyProfile,
  };

  /// Rute auth tempat user melakukan login atau registrasi Shop Sphere.
  static const Set<String> authPaths = <String>{
    AppRoutes.loginOption,
    AppRoutes.login,
    AppRoutes.userRegistration,
    AppRoutes.shopRegistration,
  };

  /// Rute yang hanya boleh diakses jika `uid` adalah pemilik/staf toko seller.
  static const Set<String> sellerOnlyPaths = <String>{
    '/seller-company',
    '/seller-portal',
  };

  void updateSession(SellerRoleSession next) {
    if (_isSameSession(_session, next)) return;
    _session = next;
    notifyListeners();
  }

  void clearSession() {
    _syncedUid = null;
    _pendingSyncUid = null;
    _isSyncing = false;

    if (!_session.isAuthenticated && _session.role == SellerAccessRole.guest) {
      return;
    }

    _session = const SellerRoleSession(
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
    required SellerRoleSession next,
  }) {
    _syncedUid = uid;
    _isSyncing = false;
    _pendingSyncUid = null;
    _session = next;
    notifyListeners();
  }

  bool _isSameSession(SellerRoleSession a, SellerRoleSession b) {
    return a.uid == b.uid &&
        a.shopUid == b.shopUid &&
        a.role == b.role &&
        a.shopId == b.shopId &&
        a.sellerEmployeeId == b.sellerEmployeeId &&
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

    // 1. Wajib login dengan FirebaseAuth (akun Shop Sphere).
    if (currentUid.isEmpty) {
      if (_session.isAuthenticated) {
        clearSession();
      }
      return isPublic ? null : AppRoutes.loginOption;
    }

    // 2. Pastikan sesi guard sudah disinkronkan dari RTDB untuk UID aktif.
    if (_syncedUid != currentUid) {
      if (!_isSyncing || _pendingSyncUid != currentUid) {
        unawaited(syncFromUid(currentUid));
      }
      // Tahan di rute saat ini sampai pengecekan RTDB selesai agar tidak
      // terjadi flicker atau redirect loop.
      return null;
    }

    // 3. Jika sedang memverifikasi, tahan di rute sekarang.
    if (_isSyncing) {
      return null;
    }

    // 4. Wajib sudah terdaftar di Shop Sphere dan memiliki `shopUid`.
    if (!_session.canAccessSellerSphere) {
      if (isPublic) return null;
      return unregisteredRedirectPath;
    }

    // 5. Jika sudah valid dan masih di halaman login/registrasi, masuk ke Home.
    if (path == AppRoutes.loginOption || path == AppRoutes.login) {
      return AppRoutes.home;
    }

    // 6. Rute khusus manajemen toko/staf seller.
    if (isSellerRoute && !_session.isSellerStaff) {
      return AppRoutes.home;
    }

    return null;
  }
}

extension SellerRoleGuardSync on SellerRoleGuard {
  /// Memeriksa secara langsung apakah [uid] memenuhi syarat masuk Seller Sphere.
  Future<bool> checkCanAccessSeller(String? uid) async {
    await syncFromUid(uid);
    return session.canAccessSellerSphere;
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

      Map<String, dynamic>? shopSphereNode;
      try {
        shopSphereNode = await rtdbService.getMap('shop_sphere/$cleanUid');
      } catch (_) {
        // Node shop_sphere bersifat opsional jika registrasi masih tercatat di users/{uid}
        shopSphereNode = null;
      }

      final currentUser = FirebaseAuth.instance.currentUser;
      final session = _mapToSession(
        uid: cleanUid,
        userMap: profile,
        shopSphereMap: shopSphereNode,
        authEmail: currentUser?.email,
      );

      _completeSync(uid: cleanUid, next: session);

      if (session.canAccessSellerSphere) {
        matrixSessionAuth.bindIdentity(
          shopUid: session.shopUid!,
          email: session.email ?? currentUser?.email,
          shopId: session.shopId,
          sellerEmployeeId: session.sellerEmployeeId,
        );
      } else {
        matrixSessionAuth.signOutSession();
      }

      await UnifiedService.instance.setUserIdentifier(cleanUid);
      await UnifiedService.instance.setUserContext(
        appKey: MatrixAppSource.sellerSphere.key,
        appLabel: MatrixAppSource.sellerSphere.label,
        uid: cleanUid,
        role: session.role.name,
      );
    } catch (e) {
      _completeSync(
        uid: cleanUid,
        next: SellerRoleSession(
          uid: cleanUid,
          role: SellerAccessRole.unregistered,
          deniedReason: 'Gagal memverifikasi akun Shop Sphere: $e',
        ),
      );
    }
  }

  SellerRoleSession _mapToSession({
    required String uid,
    required Map<String, dynamic>? userMap,
    required Map<String, dynamic>? shopSphereMap,
    String? authEmail,
  }) {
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

    String? readNonEmpty(Object? raw) {
      if (raw == null) return null;
      final value = raw.toString().trim();
      return value.isEmpty ? null : value;
    }

    // Ambil shopUid eksplisit dari node RTDB bila tersedia.
    final explicitShopUid =
        readNonEmpty(rawBindings['shopUid']) ??
        readNonEmpty(userMap?['shopUid']) ??
        readNonEmpty(shopSphereMap?['shopUid']) ??
        readNonEmpty(rawShopSphereInUser['shopUid']);

    final rawRole = (userMap?['role'] ?? userMap?['userRole'] ?? '')
        .toString()
        .trim()
        .toLowerCase();

    final hasShopSphereNode =
        shopSphereMap != null && shopSphereMap.isNotEmpty;
    final hasShopSphereFlag =
        userMap?['isShopRegistered'] == true ||
        userMap?['shopSphereRegistered'] == true ||
        rawShopSphereInUser.isNotEmpty;
    final hasShopRole =
        rawRole == 'shop' ||
        rawRole == 'shop_user' ||
        rawRole == 'buyer' ||
        rawRole == 'seller' ||
        rawRole == 'seller_staff';

    // Syarat: akun terdaftar di Shop Sphere dan memiliki shopUid valid.
    final isShopRegistered =
        hasShopSphereNode ||
        explicitShopUid != null ||
        hasShopSphereFlag ||
        (userMap != null && (bindings.shopId != null || hasShopRole));

    final resolvedShopUid =
        explicitShopUid ?? (isShopRegistered ? uid : null);

    // Syarat: sedang login menggunakan akun Shop Sphere (UID FirebaseAuth cocok
    // dengan shopUid atau sudah ter-bind di MatrixSessionAuth).
    final activeSessionShopUid = readNonEmpty(matrixSessionAuth.shopUid);
    final matchesSessionShopUid =
        activeSessionShopUid == null ||
        activeSessionShopUid == uid ||
        activeSessionShopUid == resolvedShopUid;

    final isLoggedInWithShopSphere =
        isShopRegistered &&
        resolvedShopUid != null &&
        matchesSessionShopUid;

    if (!isShopRegistered || !isLoggedInWithShopSphere) {
      return SellerRoleSession(
        uid: uid,
        email: bindings.email ?? authEmail,
        role: SellerAccessRole.unregistered,
        isShopRegistered: false,
        isLoggedInWithShopSphere: false,
        deniedReason:
            'Akun ini belum terdaftar di Shop Sphere atau belum memiliki shopUid. '
            'Silakan daftar dan login menggunakan akun Shop Sphere terlebih dahulu.',
      );
    }

    final sellerMap = userMap?['sellerStaff'] is Map
        ? Map<String, dynamic>.from(userMap!['sellerStaff'] as Map)
        : userMap?['sellerCompany'] is Map
        ? Map<String, dynamic>.from(userMap!['sellerCompany'] as Map)
        : const <String, dynamic>{};

    final companyName =
        readNonEmpty(sellerMap['companyName']) ??
        readNonEmpty(sellerMap['name']) ??
        readNonEmpty(userMap?['sellerCompanyName']);

    final isSeller =
        rawRole == 'seller_staff' ||
        rawRole == 'seller' ||
        userMap?['isSellerStaff'] == true ||
        bindings.shopId != null ||
        bindings.sellerEmployeeId != null ||
        companyName != null;

    if (isSeller) {
      return SellerRoleSession(
        uid: uid,
        shopUid: resolvedShopUid,
        email: bindings.email ?? authEmail,
        role: SellerAccessRole.sellerStaff,
        shopId: bindings.shopId,
        sellerEmployeeId: bindings.sellerEmployeeId,
        isShopRegistered: true,
        isLoggedInWithShopSphere: true,
        isMatrixStaff: bindings.hasMatrixAccess,
        sellerCompanyName: companyName,
        sellerRoleLabel:
            readNonEmpty(sellerMap['roleLabel']) ??
            readNonEmpty(userMap?['sellerRoleLabel']) ??
            'Seller',
        sellerStoreCode:
            readNonEmpty(sellerMap['storeCode']) ??
            readNonEmpty(userMap?['sellerStoreCode']),
      );
    }

    // User sudah terdaftar & login dengan akun Shop Sphere (punya shopUid),
    // sehingga tetap diizinkan masuk ke Seller Sphere (mis. untuk membuka/kelola toko).
    return SellerRoleSession(
      uid: uid,
      shopUid: resolvedShopUid,
      email: bindings.email ?? authEmail,
      role: SellerAccessRole.buyer,
      isShopRegistered: true,
      isLoggedInWithShopSphere: true,
      isMatrixStaff: bindings.hasMatrixAccess,
    );
  }
}
