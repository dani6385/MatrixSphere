// D:/matrixsphere/apps/client_connectivity/lib/navigations/client_role_guard.dart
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

  /// Akses hanya diizinkan jika user sudah login Firebase
  /// dan UID-nya terdaftar di Shop Sphere.
  bool get isAllowed => isAuthenticated && hasShopAccount;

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

  /// Mengembalikan `true` hanya jika user login Firebase dan UID terdaftar di Shop Sphere.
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

  /// Mengevaluasi akses masuk secara ketat berdasarkan pendaftaran UID di `shop_sphere/$uid`.
  Future<ClientAccessResult> evaluateClientAccess({
    String? messageOnReject,
    void Function(String message)? onRejected,
    bool signOutOnReject = false,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      final msg = messageOnReject ??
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

    final bool isRegisteredInShopSphere =
        shopAccountNode != null && shopAccountNode.isNotEmpty;

    if (!isRegisteredInShopSphere) {
      final msg = messageOnReject ??
          'Akun Anda belum terdaftar di Shop Sphere. Hubungi admin untuk mendaftarkan UID.';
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

    final roleFromShop = shopAccountNode['role']?.toString().trim() ?? '';
    final roleFromUser = userProfile?['role']?.toString().trim() ?? '';
    final roleText = roleFromShop.isNotEmpty
        ? roleFromShop
        : (roleFromUser.isNotEmpty ? roleFromUser : 'ShopMember');

    return ClientAccessResult(
      isAuthenticated: true,
      hasShopAccount: true,
      role: roleText,
    );
  }
}
