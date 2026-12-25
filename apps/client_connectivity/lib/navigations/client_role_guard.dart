import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix_sphere/navigations/app_routes.dart';
import 'package:shared_services/shared_services.dart';

/// Konteks peran pengguna di Client Sphere.
enum ClientAccessRole { guest, buyer, sellerStaff }

/// Snapshot sesi & info perusahaan seller (diisi dari unifiedService / auth state).
class ClientRoleSession {
  const ClientRoleSession({
    this.uid,
    this.role = ClientAccessRole.guest,
    this.shopId,
    this.isMatrixStaff = false,
    this.sellerCompanyName,
    this.sellerRoleLabel,
    this.sellerStoreCode,
    this.brandLogoUrl,
    this.brandBannerUrl,
  });

  final String? uid;
  final ClientAccessRole role;
  final String? shopId;
  final bool isMatrixStaff;
  final String? sellerCompanyName;
  final String? sellerRoleLabel;
  final String? sellerStoreCode;
  final String? brandLogoUrl;
  final String? brandBannerUrl;

  bool get isAuthenticated => uid != null && uid!.trim().isNotEmpty;
  bool get isSellerStaff =>
      isAuthenticated &&
      role == ClientAccessRole.sellerStaff &&
      ((shopId != null && shopId!.trim().isNotEmpty) ||
          (sellerCompanyName != null && sellerCompanyName!.trim().isNotEmpty));
}

/// Provider sesi aktif untuk GoRouter redirect & drawer role-awareness.
/// Sambungkan `updateSession(...)` ke listener auth / unifiedService saat startup & login/logout.
class ClientRoleGuard extends ChangeNotifier {
  ClientRoleGuard._();

  static final ClientRoleGuard instance = ClientRoleGuard._();

  ClientRoleSession _session = const ClientRoleSession();

  ClientRoleSession get session => _session;
  bool bypassAuthForHome = true;
  bool _matchesPrefix(String path, Set<String> routes) {
    for (final route in routes) {
      if (path == route || path.startsWith('$route/')) {
        return true;
      }
    }
    return false;
  }

  /// Rute yang boleh diakses tanpa login.
  static const Set<String> publicPaths = <String>{
    AppRoutes.home,
    AppRoutes.loginOption,
    AppRoutes.login,
    AppRoutes.userRegistration,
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
    if (!_session.isAuthenticated && _session.role == ClientAccessRole.guest) {
      return;
    }
    _session = const ClientRoleSession();
    notifyListeners();
  }

  bool _isSameSession(ClientRoleSession a, ClientRoleSession b) {
    return a.uid == b.uid &&
        a.role == b.role &&
        a.shopId == b.shopId &&
        a.isMatrixStaff == b.isMatrixStaff &&
        a.sellerCompanyName == b.sellerCompanyName &&
        a.sellerRoleLabel == b.sellerRoleLabel &&
        a.sellerStoreCode == b.sellerStoreCode &&
        a.brandLogoUrl == b.brandLogoUrl &&
        a.brandBannerUrl == b.brandBannerUrl;
  }

  /// Dipakai langsung pada `GoRouter.redirect`.
  String? redirect(BuildContext context, GoRouterState state) {
    if (bypassAuthForHome) return null;

    final path = state.uri.path;
    final isPublic = _matchesPrefix(path, publicPaths);
    final isSellerRoute = _matchesPrefix(path, sellerOnlyPaths);

    if (!_session.isAuthenticated) {
      return isPublic ? null : AppRoutes.loginOption;
    }

    if (isSellerRoute && !_session.isSellerStaff) {
      return '/company/matrix-sphere';
    }

    if (path == AppRoutes.loginOption || path == AppRoutes.login) {
      return AppRoutes.home;
    }

    return null;
  }
}

extension ClientRoleGuardSync on ClientRoleGuard {
  Future<void> syncFromUid(String? uid, {bool? bypassAuth}) async {
    if (bypassAuth != null) {
      bypassAuthForHome = bypassAuth;
    }

    final cleanUid = uid?.trim() ?? '';
    if (cleanUid.isEmpty) {
      clearSession();
      return;
    }

    final profile = await UnifiedService.instance.readUserByShopUid(cleanUid);
    if (profile == null) {
      // Fallback aman bila node users/{uid} belum ada
      updateSession(ClientRoleSession(uid: cleanUid, role: ClientAccessRole.buyer));
      return;
    }

    final session = _mapProfileToSession(cleanUid, profile);
    updateSession(session);

    await UnifiedService.instance.setUserIdentifier(cleanUid);
    await UnifiedService.instance.setUserContext(
      appKey: MatrixAppSource.clientConnect.key,
      appLabel: MatrixAppSource.clientConnect.label,
      uid: cleanUid,
      role: session.role.name,
    );
  }

  ClientRoleSession _mapProfileToSession(String uid, Map<String, dynamic> map) {
    // Sesuaikan key di bawah dengan struktur RTDB users/{uid} milikmu
    final rawRole = (map['role'] ?? map['userRole'] ?? '')
        .toString()
        .toLowerCase();
    final sellerMap = map['sellerStaff'] is Map
        ? Map<String, dynamic>.from(map['sellerStaff'] as Map)
        : map['sellerCompany'] is Map
        ? Map<String, dynamic>.from(map['sellerCompany'] as Map)
        : const <String, dynamic>{};

    final companyName =
        (sellerMap['companyName'] ??
                sellerMap['name'] ??
                map['sellerCompanyName'] ??
                '')
            .toString()
            .trim();

    final isSeller =
        rawRole == 'seller_staff' ||
        rawRole == 'seller' ||
        map['isSellerStaff'] == true ||
        companyName.isNotEmpty;

    if (isSeller && companyName.isNotEmpty) {
      return ClientRoleSession(
        uid: uid,
        role: ClientAccessRole.sellerStaff,
        sellerCompanyName: companyName,
        sellerRoleLabel:
            (sellerMap['roleLabel'] ?? map['sellerRoleLabel'] ?? 'Staff Seller')
                .toString(),
        sellerStoreCode: (sellerMap['storeCode'] ?? map['sellerStoreCode'])
            ?.toString(),
      );
    }

    return ClientRoleSession(uid: uid, role: ClientAccessRole.buyer);
  }
}
