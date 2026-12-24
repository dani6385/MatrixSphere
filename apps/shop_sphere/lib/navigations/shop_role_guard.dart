import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix_sphere/navigations/app_routes.dart';

/// Konteks peran pengguna di Shop Sphere.
enum ShopAccessRole { guest, buyer, sellerStaff }

/// Snapshot sesi & info perusahaan seller (diisi dari unifiedService / auth state).
class ShopRoleSession {
  const ShopRoleSession({
    this.uid,
    this.role = ShopAccessRole.guest,
    this.sellerCompanyName,
    this.sellerRoleLabel,
    this.sellerStoreCode,
  });

  final String? uid;
  final ShopAccessRole role;
  final String? sellerCompanyName;
  final String? sellerRoleLabel;
  final String? sellerStoreCode;

  bool get isAuthenticated => uid != null && uid!.trim().isNotEmpty;
  bool get isSellerStaff =>
      isAuthenticated &&
      role == ShopAccessRole.sellerStaff &&
      sellerCompanyName != null &&
      sellerCompanyName!.trim().isNotEmpty;
}

/// Provider sesi aktif untuk GoRouter redirect & drawer role-awareness.
/// Sambungkan `updateSession(...)` ke listener auth / unifiedService saat startup & login/logout.
class ShopRoleGuard extends ChangeNotifier {
  ShopRoleGuard._();

  static final ShopRoleGuard instance = ShopRoleGuard._();

  ShopRoleSession _session = const ShopRoleSession();

  ShopRoleSession get session => _session;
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
    AppRoutes.loginOptions,
    AppRoutes.login,
    AppRoutes.userRegistration,
    AppRoutes.companyProfile,
  };

  /// Rute yang hanya boleh diakses jika `uid` adalah pekerja/staf seller.
  static const Set<String> sellerOnlyPaths = <String>{
    '/seller-company',
    '/seller-portal',
  };

  void updateSession(ShopRoleSession next) {
    if (_isSameSession(_session, next)) return;
    _session = next;
    notifyListeners();
  }

  void clearSession() {
    if (!_session.isAuthenticated && _session.role == ShopAccessRole.guest) {
      return;
    }
    _session = const ShopRoleSession();
    notifyListeners();
  }

  bool _isSameSession(ShopRoleSession a, ShopRoleSession b) {
    return a.uid == b.uid &&
        a.role == b.role &&
        a.sellerCompanyName == b.sellerCompanyName &&
        a.sellerRoleLabel == b.sellerRoleLabel &&
        a.sellerStoreCode == b.sellerStoreCode;
  }

  /// Dipakai langsung pada `GoRouter.redirect`.
  String? redirect(BuildContext context, GoRouterState state) {
    if (bypassAuthForHome) return null;

    final path = state.uri.path;
    final isPublic = _matchesPrefix(path, publicPaths);
    final isSellerRoute = _matchesPrefix(path, sellerOnlyPaths);

    if (!_session.isAuthenticated) {
      return isPublic ? null : AppRoutes.loginOptions;
    }

    if (isSellerRoute && !_session.isSellerStaff) {
      return '/company/matrix-sphere';
    }

    if (path == AppRoutes.loginOptions || path == AppRoutes.login) {
      return AppRoutes.home;
    }

    return null;
  }
}
