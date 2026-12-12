// matrixsphere/apps/shop_sphere/lib/navigations/shop_role_guard.dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_services/shared_services.dart';

class ShopAccessResult {
  final bool isAuthenticated;
  final bool hasShopAccount;
  final String? role;
  final String? rejectMessage;

  const ShopAccessResult({
    required this.isAuthenticated,
    required this.hasShopAccount,
    this.role,
    this.rejectMessage,
  });

  const ShopAccessResult.guest()
    : isAuthenticated = false,
      hasShopAccount = false,
      role = null,
      rejectMessage =
          'Silakan login menggunakan akun Firebase terlebih dahulu.';
}

class ShopRoleGuard {
  final RtdbService _rtdbService;
  final FirebaseAuth _auth;

  ShopRoleGuard({RtdbService? rtdbService, FirebaseAuth? auth})
    : _rtdbService = rtdbService ?? RtdbService(),
      _auth = auth ?? FirebaseAuth.instance;

  /// Mengembalikan `true` jika pengguna sudah login Firebase
  /// dan memiliki akun/profil `shop_sphere`.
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
    return result.isAuthenticated && result.hasShopAccount;
  }

  /// Mengevaluasi akses masuk `shop_sphere`:
  /// - Semua user yang login Firebase boleh masuk.
  /// - Anggota wajib memiliki akun `shop_sphere` (tanpa mengecek `shopUid`).
  Future<ShopAccessResult> evaluateShopAccess({
    String? messageOnReject,
    void Function(String message)? onRejected,
    bool signOutOnReject = false,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      final msg =
          messageOnReject ??
          'Silakan login menggunakan autentikasi Firebase untuk masuk ke Shop Sphere.';
      onRejected?.call(msg);
      return ShopAccessResult(
        isAuthenticated: false,
        hasShopAccount: false,
        rejectMessage: msg,
      );
    }

    final uid = user.uid;
    final userProfile = await _rtdbService.getMap('users/$uid');
    final shopAccountNode = await _rtdbService.getMap('shop_sphere/$uid');

    if (userProfile != null && userProfile['isActive'] == false) {
      final msg = messageOnReject ?? 'Akun pengguna sedang dinonaktifkan.';
      if (signOutOnReject) {
        await _auth.signOut();
      }
      onRejected?.call(msg);
      return ShopAccessResult(
        isAuthenticated: !signOutOnReject,
        hasShopAccount: false,
        rejectMessage: msg,
      );
    }

    final rolesMap = userProfile?['roles'] is Map
        ? Map<String, dynamic>.from(userProfile!['roles'] as Map)
        : <String, dynamic>{};

    // Cek keanggotaan akun Shop Sphere saja (bukan kepemilikan toko / shopUid)
    final hasShopAccount =
        rolesMap['isShopMember'] == true ||
        rolesMap['isSeller'] == true ||
        userProfile?['hasShopAccount'] == true ||
        shopAccountNode != null;

    final roleText = (userProfile?['role']?.toString().trim() ?? '').isNotEmpty
        ? userProfile!['role'].toString().trim()
        : 'Pembeli';

    if (!hasShopAccount) {
      final msg =
          messageOnReject ??
          'Setiap anggota wajib memiliki akun Shop Sphere. Silakan daftar akun Shop Sphere terlebih dahulu.';
      if (signOutOnReject) {
        await _auth.signOut();
      }
      onRejected?.call(msg);
      return ShopAccessResult(
        isAuthenticated: true,
        hasShopAccount: false,
        role: roleText,
        rejectMessage: msg,
      );
    }

    return ShopAccessResult(
      isAuthenticated: true,
      hasShopAccount: true,
      role: roleText,
    );
  }
}
