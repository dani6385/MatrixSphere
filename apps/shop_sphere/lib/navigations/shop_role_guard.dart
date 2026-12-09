import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_services/shared_services.dart';

class ShopAccessResult {
  final bool isAuthenticated;
  final bool hasShopAccess;
  final String? shopUid;
  final String? role;
  final String? rejectMessage;

  const ShopAccessResult({
    required this.isAuthenticated,
    required this.hasShopAccess,
    this.shopUid,
    this.role,
    this.rejectMessage,
  });

  const ShopAccessResult.guest()
      : isAuthenticated = false,
        hasShopAccess = false,
        shopUid = null,
        role = null,
        rejectMessage = null;
}

class ShopRoleGuard {
  final RtdbService _rtdbService;
  final FirebaseAuth _auth;

  ShopRoleGuard({RtdbService? rtdbService, FirebaseAuth? auth})
      : _rtdbService = rtdbService ?? RtdbService(),
        _auth = auth ?? FirebaseAuth.instance;

  /// Membaca `users/$uid` untuk mengambil `role` dan `shopUid` untuk kebutuhan modul lain.
  /// Mengembalikan `true` jika memenuhi syarat akses toko (`shopUid` aktif),
  /// atau `false` jika belum memenuhi syarat akses toko (tanpa memaksa logout jika hanya user biasa).
  Future<bool> verifyShopAccess({
    String? messageOnReject,
    void Function(String message)? onRejected,
    bool signOutOnReject = false,
  }) async {
    final result = await evaluateShopAccess(
      messageOnReject: messageOnReject,
      onRejected: onRejected,
      signOutOnReject: signOutOnReject,
    );
    return result.hasShopAccess;
  }

  Future<ShopAccessResult> evaluateShopAccess({
    String? messageOnReject,
    void Function(String message)? onRejected,
    bool signOutOnReject = false,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      return const ShopAccessResult.guest();
    }

    final uid = user.uid;
    final userProfile = await _rtdbService.getMap('users/$uid');
    if (userProfile == null) {
      final msg = messageOnReject ??
          'Data profil di users/$uid belum ditemukan.';
      if (signOutOnReject) {
        await _auth.signOut();
      }
      onRejected?.call(msg);
      return ShopAccessResult(
        isAuthenticated: !signOutOnReject,
        hasShopAccess: false,
        rejectMessage: msg,
      );
    }

    final role = userProfile['role']?.toString().trim() ?? '';
    final shopUidFromUser =
        (userProfile['shopUid'] ?? userProfile['shopId'])?.toString().trim() ?? '';

    String resolvedShopUid = shopUidFromUser;
    if (resolvedShopUid.isEmpty) {
      final shopProfile = await _rtdbService.getMap('shop_sphere/$uid');
      if (shopProfile != null) {
        resolvedShopUid =
            (shopProfile['shopUid'] ?? shopProfile['id'] ?? uid).toString().trim();
      }
    }

    if (role.isEmpty) {
      final msg = messageOnReject ?? 'Role pada users/$uid belum diatur.';
      if (signOutOnReject) {
        await _auth.signOut();
      }
      onRejected?.call(msg);
      return ShopAccessResult(
        isAuthenticated: !signOutOnReject,
        hasShopAccess: false,
        shopUid: resolvedShopUid.isNotEmpty ? resolvedShopUid : null,
        rejectMessage: msg,
      );
    }

    if (resolvedShopUid.isEmpty) {
      final msg = messageOnReject ??
          'UID Shop belum tersedia pada users/$uid untuk akses modul toko.';
      if (signOutOnReject) {
        await _auth.signOut();
      }
      onRejected?.call(msg);
      return ShopAccessResult(
        isAuthenticated: !signOutOnReject,
        hasShopAccess: false,
        role: role,
        rejectMessage: msg,
      );
    }

    return ShopAccessResult(
      isAuthenticated: true,
      hasShopAccess: true,
      shopUid: resolvedShopUid,
      role: role,
    );
  }
}