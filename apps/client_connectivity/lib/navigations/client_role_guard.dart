// matrixsphere/apps/shop_sphere/lib/navigations/shop_role_guard.dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_services/shared_services.dart';

class ClientAccessResult {
  final bool isAuthenticated;
  final bool hasShopAccount;
  final String? role;
  final String? rejectMessage;

  const ClientAccessResult({
    required this.isAuthenticated,
    required this.hasShopAccount,
    this.role,
    this.rejectMessage,
  });

  /// Di Client Sphere versi longgar, user yang sudah login Firebase
  /// dan tidak dinonaktifkan diizinkan masuk meskipun profil/akun
  /// `Client_sphere` belum lengkap.
  bool get isAllowed => isAuthenticated;

  const ClientAccessResult.guest()
    : isAuthenticated = false,
      hasShopAccount = false,
      role = null,
      rejectMessage =
          'Silakan login menggunakan akun Firebase terlebih dahulu.';
}

class ClientRoleGuard {
  final RtdbService _rtdbService;
  final FirebaseAuth _auth;

  ClientRoleGuard({RtdbService? rtdbService, FirebaseAuth? auth})
    : _rtdbService = rtdbService ?? RtdbService(),
      _auth = auth ?? FirebaseAuth.instance;

  /// Mengembalikan `true` jika pengguna sudah login Firebase dan akunnya tidak dinonaktifkan.
  Future<bool> verifyClientAccess({
    String? messageOnReject,
    void Function(String message)? onRejected,
    bool signOutOnReject = false,
  }) async {
    final result = await evaluateClientAccess(
      messageOnReject: messageOnReject,
      onRejected: onRejected,
      signOutOnReject: signOutOnReject,
    );
    return result.isAllowed;
  }

  /// Mengevaluasi akses masuk `Client_sphere` secara longgar:
  /// - Semua user yang login Firebase boleh masuk (selama `isActive != false`).
  /// - `hasClientAccount` hanya menjadi penanda kelengkapan akun/profil toko,
  ///   bukan penghalang masuk.
  Future<ClientAccessResult> evaluateClientAccess({
    String? messageOnReject,
    void Function(String message)? onRejected,
    bool signOutOnReject = false,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      final msg =
          messageOnReject ??
          'Silakan login menggunakan autentikasi Firebase untuk masuk ke Client Sphere.';
      onRejected?.call(msg);
      return ClientAccessResult(
        isAuthenticated: false,
        hasShopAccount: false,
        rejectMessage: msg,
      );
    }

    final uid = user.uid;

    Map<String, dynamic>? userProfile;
    Map<String, dynamic>? shopAccountNode;

    try {
      userProfile = await _rtdbService.getMap('users/$uid');
    } catch (_) {
      userProfile = null;
    }

    try {
      shopAccountNode = await _rtdbService.getMap('shop_sphere/$uid');
    } catch (_) {
      shopAccountNode = null;
    }

    if (userProfile != null && userProfile['isActive'] == false) {
      final msg = messageOnReject ?? 'Akun pengguna sedang dinonaktifkan.';
      if (signOutOnReject) {
        await _auth.signOut();
      }
      onRejected?.call(msg);
      return ClientAccessResult(
        isAuthenticated: !signOutOnReject,
        hasShopAccount: false,
        rejectMessage: msg,
      );
    }

    final rolesMap = userProfile?['roles'] is Map
        ? Map<String, dynamic>.from(userProfile!['roles'] as Map)
        : <String, dynamic>{};

    final hasShopAccount =
        rolesMap['isShopMember'] == true ||
        rolesMap['isSeller'] == true ||
        userProfile?['hasShopAccount'] == true ||
        userProfile?['isShopMember'] == true ||
        shopAccountNode != null;

    final roleText = (userProfile?['role']?.toString().trim() ?? '').isNotEmpty
        ? userProfile!['role'].toString().trim()
        : 'Pembeli';

    return ClientAccessResult(
      isAuthenticated: true,
      hasShopAccount: hasShopAccount,
      role: roleText,
    );
  }
}
