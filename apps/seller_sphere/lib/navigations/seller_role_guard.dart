import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix_sphere/navigations/app_routes.dart';
import 'package:shared_services/shared_services.dart';

import 'division_access.dart';

/// Konteks peran pengguna di Seller Sphere.
enum SellerAccessRole { unauthenticated, unregistered, sellerStaff }

/// Snapshot sesi & status kepemilikan akun Shop Sphere (`shopUid`)
/// untuk mengizinkan akses ke Seller Sphere.
class SellerRoleSession {
  const SellerRoleSession({
    this.uid,
    this.shopUid,
    this.role = SellerAccessRole.unauthenticated,
    this.shopId,
    this.salesAccountId,
    this.sellerEmployeeId,
    this.email,
    this.isShopRegistered = false,
    this.isLoggedInWithShopSphere = false,
    this.isShopApprovedByMatrix = false,
    this.shopApprovalStatus,
    this.approvedByUid,
    this.approvedAt,
    this.isMatrixStaff = false,
    this.sellerCompanyName,
    this.sellerRoleLabel,
    this.sellerStoreCode,
    this.brandLogoUrl,
    this.brandBannerUrl,
    this.divisions = const <int>{},
    this.deniedReason,
  });

  final String? uid;
  final String? shopUid;
  final SellerAccessRole role;
  final String? shopId;
  final String? salesAccountId;
  final String? sellerEmployeeId;
  final String? email;
  final bool isShopRegistered;
  final bool isLoggedInWithShopSphere;
  final bool isShopApprovedByMatrix;
  final String? shopApprovalStatus;
  final String? approvedByUid;
  final String? approvedAt;
  final bool isMatrixStaff;
  final String? sellerCompanyName;
  final String? sellerRoleLabel;
  final String? sellerStoreCode;
  final String? brandLogoUrl;
  final String? brandBannerUrl;
  final Set<int> divisions;
  final String? deniedReason;

  bool get isAuthenticated => uid != null && uid!.trim().isNotEmpty;

  bool get hasValidShopUid =>
      shopUid != null && shopUid!.trim().isNotEmpty;

  bool get hasValidShopId =>
      shopId != null && shopId!.trim().isNotEmpty;

  /// Cek cepat sinkron apakah sesi aktif memiliki akses [division].
  /// Tidak ada bypass akses penuh untuk Owner (19), Manager (18), maupun
  /// Super Admin (20); setiap divisi 2–20 otomatis disertai Divisi 1.
  bool hasDivision(int division) {
    if (!canAccessSellerSphere) return false;
    final normalized = normalizeDivisionsWithBasic(divisions);
    if (division == SellerDivisionAccess.basic && normalized.isNotEmpty) {
      return true;
    }
    if (normalized.contains(division)) {
      if (division == SellerDivisionAccess.auditor ||
          division == SellerDivisionAccess.manager ||
          division == SellerDivisionAccess.owner ||
          division == SellerDivisionAccess.superAdmin) {
        return true;
      }
      return normalized.length >= minRequiredSellerDivisionsPerUid;
    }
    return false;
  }

  /// Cek apakah sesi aktif memiliki salah satu dari [required].
  bool hasAnyDivision(Iterable<int> required) =>
      required.any((division) => hasDivision(division));

  /// Syarat utama masuk sebagai Seller di Seller Sphere:
  /// 1. Sudah login (FirebaseAuth / akun Shop Sphere)
  /// 2. Sudah terdaftar di Shop Sphere dan memiliki `shopUid`
  /// 3. Memiliki `shopId` valid (dari `uid_access` atau `users`)
  /// 4. `shopId` sudah mendapat approval / verifikasi dari Matrix Sphere
  bool get canAccessSellerSphere =>
      isAuthenticated &&
      isLoggedInWithShopSphere &&
      isShopRegistered &&
      hasValidShopUid &&
      hasValidShopId &&
      isShopApprovedByMatrix;

  /// Syarat khusus rute manajemen toko/perusahaan seller.
  bool get isSellerStaff =>
      canAccessSellerSphere && role == SellerAccessRole.sellerStaff;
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

  /// Cek sinkron divisi Seller Sphere pada sesi aktif.
  bool hasDivision(int division) => _session.hasDivision(division);

  /// Nonaktif secara default agar guard `shopUid` + login Shop Sphere aktif.
  bool bypassAuthForHome = false;

  /// Rute tujuan bila user belum login / belum memiliki `shopUid` seller
  /// atau belum mendapat approval Matrix Sphere.
  String unregisteredRedirectPath = AppRoutes.loginOption;

  bool _matchesPrefix(String path, Set<String> routes) {
    for (final route in routes) {
      if (path == route || path.startsWith('$route/')) {
        return true;
      }
    }
    return false;
  }

  /// Rute yang boleh diakses tanpa login / sebelum lolos verifikasi seller.
  /// Seluruh layar utama Seller Sphere wajib login akun Shop Sphere,
  /// memiliki `shopId` valid, dan sudah mendapat approval Matrix Sphere.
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

    if (!_session.isAuthenticated &&
        _session.role == SellerAccessRole.unauthenticated) {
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
        a.salesAccountId == b.salesAccountId &&
        a.sellerEmployeeId == b.sellerEmployeeId &&
        a.email == b.email &&
        a.isShopRegistered == b.isShopRegistered &&
        a.isLoggedInWithShopSphere == b.isLoggedInWithShopSphere &&
        a.isShopApprovedByMatrix == b.isShopApprovedByMatrix &&
        a.shopApprovalStatus == b.shopApprovalStatus &&
        a.approvedByUid == b.approvedByUid &&
        a.approvedAt == b.approvedAt &&
        a.isMatrixStaff == b.isMatrixStaff &&
        a.sellerCompanyName == b.sellerCompanyName &&
        a.sellerRoleLabel == b.sellerRoleLabel &&
        a.sellerStoreCode == b.sellerStoreCode &&
        a.brandLogoUrl == b.brandLogoUrl &&
        a.brandBannerUrl == b.brandBannerUrl &&
        a.divisions.length == b.divisions.length &&
        a.divisions.containsAll(b.divisions) &&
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

    // 1. Wajib login: arahkan langsung ke halaman Login Option.
    if (currentUid.isEmpty) {
      if (_session.isAuthenticated) {
        clearSession();
      }
      return isPublic ? null : AppRoutes.loginOption;
    }

    // 1b. Sesi tamu (anonymous) tidak perlu membaca approval RTDB dulu
    // dan tetap tertahan di rute auth / publik.
    if (currentUser != null && currentUser.isAnonymous) {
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
      Future<Map<String, dynamic>?> safeGetMap(String path) async {
        try {
          return await rtdbService.getMap(path);
        } catch (_) {
          return null;
        }
      }

      final profile = await UnifiedService.instance.readUserByShopUid(cleanUid);
      final uidAccessNode = await safeGetMap('uid_access/$cleanUid');

      final candidateShopId = _resolveShopId(
        userMap: profile,
        uidAccessMap: uidAccessNode,
      );

      Map<String, dynamic>? latestApprovalNode;
      Map<String, dynamic>? sellerNode;
      Map<String, dynamic>? sellerSphereShopNode;
      Map<String, dynamic>? matrixShopApprovalNode;

      if (candidateShopId != null) {
        final approvalResults = await Future.wait<Map<String, dynamic>?>([
          safeGetMap('approvals/shops/$candidateShopId/latestApproval'),
          safeGetMap('shopId/$candidateShopId'),
          safeGetMap('approvals/users/$cleanUid'),
        ]);
        latestApprovalNode = approvalResults[0];
        sellerNode = approvalResults[1];
        sellerSphereShopNode = approvalResults[1];
        matrixShopApprovalNode = approvalResults[2];
      }

      final currentUser = FirebaseAuth.instance.currentUser;
      final session = _mapToSession(
        uid: cleanUid,
        userMap: profile,
        uidAccessMap: uidAccessNode,
        latestApprovalMap: latestApprovalNode,
        sellerMap: sellerNode,
        sellerSphereShopMap: sellerSphereShopNode,
        matrixShopApprovalMap: matrixShopApprovalNode,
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

  String? _readNonEmpty(Object? raw) {
    if (raw == null) return null;
    final value = raw.toString().trim();
    return value.isEmpty ? null : value;
  }

  String? _firstEnabledShopKey(Object? rawMap) {
    if (rawMap is! Map) return null;
    for (final entry in rawMap.entries) {
      final key = entry.key.toString().trim();
      final value = entry.value;
      if (key.isEmpty) continue;
      if (value == true || (value is Map && value.isNotEmpty)) {
        return key;
      }
    }
    return null;
  }

  /// Resolves `shopId` according to RTDB schema priority:
  /// 1. `uid_access/{uid}.primaryShopId` / `ownedShops` / `sellerShops`
  /// 2. `users/{uid}.primaryShopId` / `bindings.shopId` / `shopId`
  String? _resolveShopId({
    required Map<String, dynamic>? userMap,
    required Map<String, dynamic>? uidAccessMap,
  }) {
    final rawBindings = userMap?['bindings'] is Map
        ? Map<String, dynamic>.from(userMap!['bindings'] as Map)
        : const <String, dynamic>{};

    return _readNonEmpty(uidAccessMap?['primaryShopId']) ??
        _firstEnabledShopKey(uidAccessMap?['ownedShops']) ??
        _firstEnabledShopKey(uidAccessMap?['sellerShops']) ??
        _readNonEmpty(userMap?['primaryShopId']) ??
        _readNonEmpty(rawBindings['shopId']) ??
        _readNonEmpty(userMap?['shopId']);
  }

  ({
    bool isApproved,
    String status,
    String? approvedByUid,
    String? approvedAt,
  }) _evaluateMatrixShopApproval({
    required String shopId,
    required Map<String, dynamic>? latestApprovalMap,
    required Map<String, dynamic>? sellerMap,
    required Map<String, dynamic>? sellerSphereShopMap,
    required Map<String, dynamic>? matrixShopApprovalMap,
  }) {
    const approvedStatuses = <String>{'approved', 'verified', 'active'};
    const blockedStatuses = <String>{
      'rejected',
      'revoked',
      'suspended',
      'blocked',
      'inactive',
      'banned',
    };

    String? normalizedStatus(Object? raw) {
      final value = _readNonEmpty(raw)?.toLowerCase();
      return value;
    }

    final latestStatus = normalizedStatus(latestApprovalMap?['status']);
    final sellerStatus = normalizedStatus(sellerMap?['status']);
    final sphereStatus = normalizedStatus(sellerSphereShopMap?['status']);
    final matrixApprovalShopId = _readNonEmpty(matrixShopApprovalMap?['shopId']);
    final matchesMatrixApprovalShop =
        matrixApprovalShopId == null || matrixApprovalShopId == shopId;
    final matrixStatus = matchesMatrixApprovalShop
        ? normalizedStatus(matrixShopApprovalMap?['status'])
        : null;

    final approvedByUid =
        _readNonEmpty(latestApprovalMap?['approvedByUid']) ??
        _readNonEmpty(sellerMap?['verifiedBy']) ??
        (matchesMatrixApprovalShop
            ? _readNonEmpty(matrixShopApprovalMap?['approvedByUid']) ??
                _readNonEmpty(matrixShopApprovalMap?['verifiedBy'])
            : null);

    final approvedAt =
        _readNonEmpty(latestApprovalMap?['approvedAt']) ??
        _readNonEmpty(sellerMap?['verifiedAt']) ??
        (matchesMatrixApprovalShop
            ? _readNonEmpty(matrixShopApprovalMap?['approvedAt']) ??
                _readNonEmpty(matrixShopApprovalMap?['verifiedAt'])
            : null);

    // 1. Cek penolakan / penonaktifan eksplisit terlebih dahulu.
    if (latestStatus != null && blockedStatuses.contains(latestStatus)) {
      return (
        isApproved: false,
        status: latestStatus,
        approvedByUid: approvedByUid,
        approvedAt: approvedAt,
      );
    }
    if (sellerMap?['active'] == false ||
        (sellerStatus != null && blockedStatuses.contains(sellerStatus))) {
      return (
        isApproved: false,
        status: sellerStatus ?? 'inactive',
        approvedByUid: approvedByUid,
        approvedAt: approvedAt,
      );
    }
    if (sphereStatus != null && blockedStatuses.contains(sphereStatus)) {
      return (
        isApproved: false,
        status: sphereStatus,
        approvedByUid: approvedByUid,
        approvedAt: approvedAt,
      );
    }
    if (matrixStatus != null && blockedStatuses.contains(matrixStatus)) {
      return (
        isApproved: false,
        status: matrixStatus,
        approvedByUid: approvedByUid,
        approvedAt: approvedAt,
      );
    }

    // 2. Cek bukti approval / verifikasi resmi dari Matrix Sphere:
    //    - `approvals/shops/{shopId}/latestApproval` (status approved/verified/active)
    //    - `shopId/{shopId}.verified == true`
    //    - `approvals/users/{uid}` (approved/verified == true atau status disetujui)
    final approvedByLatestNode =
        latestApprovalMap != null &&
        ((latestStatus != null && approvedStatuses.contains(latestStatus)) ||
            latestApprovalMap['approved'] == true);

    final approvedBySellerNode =
        sellerMap?['verified'] == true && sellerMap?['active'] != false;

    final approvedBySphereNode = sellerSphereShopMap?['verified'] == true;

    final approvedByMatrixUserNode =
        matchesMatrixApprovalShop &&
        matrixShopApprovalMap != null &&
        (matrixShopApprovalMap['approved'] == true ||
            matrixShopApprovalMap['verified'] == true ||
            (matrixStatus != null && approvedStatuses.contains(matrixStatus)));

    final isApproved =
        approvedByLatestNode ||
        approvedBySellerNode ||
        approvedBySphereNode ||
        approvedByMatrixUserNode;

    if (isApproved) {
      return (
        isApproved: true,
        status: latestStatus ?? 'approved',
        approvedByUid: approvedByUid,
        approvedAt: approvedAt,
      );
    }

    final pendingStatus =
        latestStatus ?? matrixStatus ?? sellerStatus ?? sphereStatus ?? 'pending';
    return (
      isApproved: false,
      status: pendingStatus,
      approvedByUid: approvedByUid,
      approvedAt: approvedAt,
    );
  }

  SellerRoleSession _mapToSession({
    required String uid,
    required Map<String, dynamic>? userMap,
    required Map<String, dynamic>? uidAccessMap,
    required Map<String, dynamic>? latestApprovalMap,
    required Map<String, dynamic>? sellerMap,
    required Map<String, dynamic>? sellerSphereShopMap,
    required Map<String, dynamic>? matrixShopApprovalMap,
    String? authEmail,
  }) {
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

    // Ambil shopUid eksplisit dari node RTDB bila tersedia.
    final explicitShopUid =
        _readNonEmpty(rawBindings['shopUid']) ??
        _readNonEmpty(userMap?['shopUid']) ??
        _readNonEmpty(rawShopSphereInUser['shopUid']);

    final resolvedShopId = _resolveShopId(
      userMap: userMap,
      uidAccessMap: uidAccessMap,
    );

    final resolvedSalesAccountId =
        _readNonEmpty(uidAccessMap?['salesAccountId']) ??
        _readNonEmpty(userMap?['salesAccountId']);

    final userStatus = _readNonEmpty(userMap?['status'])?.toLowerCase();
    final rawRole = (userMap?['role'] ?? userMap?['userRole'] ?? '')
        .toString()
        .trim()
        .toLowerCase();

    final hasShopSphereFlag =
        userStatus == 'buyer' ||
        userMap?['hasShopAccount'] == true ||
        userMap?['isShopMember'] == true ||
        userMap?['isShopRegistered'] == true ||
        userMap?['shopSphereRegistered'] == true ||
        allowedShopRoles.contains(rawRole) ||
        rawShopSphereInUser.isNotEmpty;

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

    // Syarat wajib Seller Sphere:
    // 1. UID harus terdaftar sebagai seller dan memiliki shopId valid.
    if (!isShopRegistered || !isLoggedInWithShopSphere || resolvedShopId == null) {
      return SellerRoleSession(
        uid: uid,
        shopUid: resolvedShopUid,
        email: bindings.email ?? authEmail,
        role: SellerAccessRole.unregistered,
        salesAccountId: resolvedSalesAccountId,
        isShopRegistered: isShopRegistered,
        isLoggedInWithShopSphere: isLoggedInWithShopSphere,
        isMatrixStaff:
            bindings.hasMatrixAccess ||
            uidAccessMap?['matrixActive'] == true,
        deniedReason:
            'Anda belum memiliki toko. Segera lakukan pendaftaran toko.',
      );
    }

    // 2. shopId wajib sudah mendapat approval / verifikasi dari Matrix Sphere.
    final approval = _evaluateMatrixShopApproval(
      shopId: resolvedShopId,
      latestApprovalMap: latestApprovalMap,
      sellerMap: sellerMap,
      sellerSphereShopMap: sellerSphereShopMap,
      matrixShopApprovalMap: matrixShopApprovalMap,
    );

    if (!approval.isApproved) {
      return SellerRoleSession(
        uid: uid,
        shopUid: resolvedShopUid,
        email: bindings.email ?? authEmail,
        role: SellerAccessRole.unregistered,
        shopId: resolvedShopId,
        salesAccountId: resolvedSalesAccountId,
        isShopRegistered: true,
        isLoggedInWithShopSphere: true,
        isShopApprovedByMatrix: false,
        shopApprovalStatus: approval.status,
        approvedByUid: approval.approvedByUid,
        approvedAt: approval.approvedAt,
        isMatrixStaff:
            bindings.hasMatrixAccess ||
            uidAccessMap?['matrixActive'] == true,
        deniedReason:
            'Toko ($resolvedShopId) belum mendapat approval dari Matrix Sphere '
            '(status: ${approval.status}).',
      );
    }

    final sellerInfoMap = userMap?['sellerStaff'] is Map
        ? Map<String, dynamic>.from(userMap!['sellerStaff'] as Map)
        : userMap?['sellerCompany'] is Map
        ? Map<String, dynamic>.from(userMap!['sellerCompany'] as Map)
        : const <String, dynamic>{};

    final companyName =
        _readNonEmpty(sellerInfoMap['companyName']) ??
        _readNonEmpty(sellerInfoMap['name']) ??
        _readNonEmpty(userMap?['sellerCompanyName']);

    final isSeller =
        resolvedShopId.isNotEmpty ||
        rawRole == 'seller_staff' ||
        rawRole == 'seller' ||
        userMap?['isSellerStaff'] == true ||
        bindings.sellerEmployeeId != null;

    final resolvedDivisions = resolveSellerDivisionsFromMaps(
      uid: uid,
      shopId: resolvedShopId,
      uidAccessMap: uidAccessMap,
      sellerMap: sellerMap,
      sellerSphereShopMap: sellerSphereShopMap,
    );

    return SellerRoleSession(
      uid: uid,
      shopUid: resolvedShopUid,
      email: bindings.email ?? authEmail,
      role: isSeller
          ? SellerAccessRole.sellerStaff
          : SellerAccessRole.unregistered,
      shopId: resolvedShopId,
      salesAccountId: resolvedSalesAccountId,
      sellerEmployeeId: bindings.sellerEmployeeId,
      isShopRegistered: true,
      isLoggedInWithShopSphere: true,
      isShopApprovedByMatrix: true,
      shopApprovalStatus: approval.status,
      approvedByUid: approval.approvedByUid,
      approvedAt: approval.approvedAt,
      isMatrixStaff:
          bindings.hasMatrixAccess ||
          uidAccessMap?['matrixActive'] == true,
      sellerCompanyName: companyName,
      sellerRoleLabel:
          _readNonEmpty(sellerInfoMap['roleLabel']) ??
          _readNonEmpty(userMap?['sellerRoleLabel']) ??
          'Seller',
      sellerStoreCode:
          _readNonEmpty(sellerInfoMap['storeCode']) ??
          _readNonEmpty(userMap?['sellerStoreCode']),
      divisions: resolvedDivisions,
    );
  }
}
