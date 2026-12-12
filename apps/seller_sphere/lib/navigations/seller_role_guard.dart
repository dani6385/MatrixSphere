// matrixsphere/apps/seller_sphere/lib/navigations/seller_role_guard.dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_services/shared_services.dart';

class SellerAccessResult {
  final bool isAuthenticated;
  final bool isSeller;
  final bool isMatrixVerified;
  final String? verifiedBy;
  final String? verifiedAt;
  final String? verificationStatus;
  final String? role;
  final String? rejectMessage;

  const SellerAccessResult({
    required this.isAuthenticated,
    required this.isSeller,
    required this.isMatrixVerified,
    this.verifiedBy,
    this.verifiedAt,
    this.verificationStatus,
    this.role,
    this.rejectMessage,
  });

  bool get isAllowed => isAuthenticated && isSeller && isMatrixVerified;

  const SellerAccessResult.guest({
    String message = 'Silakan login menggunakan akun Firebase terlebih dahulu.',
  })  : isAuthenticated = false,
        isSeller = false,
        isMatrixVerified = false,
        verifiedBy = null,
        verifiedAt = null,
        verificationStatus = null,
        role = null,
        rejectMessage = message;
}

class SellerRoleGuard {
  final RtdbService _rtdbService;
  final FirebaseAuth _auth;

  SellerRoleGuard({RtdbService? rtdbService, FirebaseAuth? auth})
      : _rtdbService = rtdbService ?? RtdbService(),
        _auth = auth ?? FirebaseAuth.instance;

  /// Mengembalikan `true` jika pengguna terautentikasi, berhak sebagai Seller,
  /// dan sudah lolos verifikasi Matrix.
  Future<bool> verifySellerAccess({
    String? messageOnReject,
    void Function(String message)? onRejected,
    bool signOutOnReject = false,
    bool requireMatrixVerification = true,
  }) async {
    final result = await evaluateSellerAccess(
      messageOnReject: messageOnReject,
      onRejected: onRejected,
      signOutOnReject: signOutOnReject,
      requireMatrixVerification: requireMatrixVerification,
    );
    return requireMatrixVerification
        ? result.isAllowed
        : (result.isAuthenticated && result.isSeller);
  }

  /// Mengevaluasi akses pekerja/akun Seller beserta detail verifikasi Matrix.
  Future<SellerAccessResult> evaluateSellerAccess({
    String? messageOnReject,
    void Function(String message)? onRejected,
    bool signOutOnReject = false,
    bool requireMatrixVerification = true,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      final msg = messageOnReject ??
          'Silakan login menggunakan akun Firebase untuk mengakses Seller Sphere.';
      onRejected?.call(msg);
      return SellerAccessResult.guest(message: msg);
    }

    final uid = user.uid;
    final email = (user.email ?? '').trim().toLowerCase();

    final userProfile = await _rtdbService.getMap('users/$uid');
    final sellerNode = await _rtdbService.getMap('seller_sphere/$uid');

    final rolesMap = userProfile?['roles'] is Map
        ? Map<String, dynamic>.from(userProfile!['roles'] as Map)
        : const <String, dynamic>{};

    final sellerRolesMap = sellerNode?['roles'] is Map
        ? Map<String, dynamic>.from(sellerNode!['roles'] as Map)
        : const <String, dynamic>{};

    final verifiedBy = _firstNonEmptyString([
      sellerNode?['verifiedBy'],
      sellerNode?['diverifikasiOleh'],
      userProfile?['verifiedBy'],
      userProfile?['diverifikasiOleh'],
    ]);

    final verifiedAt = _formatTimestampOrString(
      sellerNode?['verifiedAt'] ??
          sellerNode?['waktuVerifikasi'] ??
          userProfile?['verifiedAt'] ??
          userProfile?['waktuVerifikasi'],
    );

    final verificationStatus = _firstNonEmptyString([
      sellerNode?['verificationStatus'],
      sellerNode?['statusVerifikasi'],
      userProfile?['verificationStatus'],
      userProfile?['statusVerifikasi'],
    ]);

    final roleText = _firstNonEmptyString([
      sellerNode?['role'],
      userProfile?['role'],
      userProfile?['jabatan'],
    ]) ?? 'Seller';

    // 1. Cek profil pengguna & status aktif
    if (userProfile == null) {
      final msg = messageOnReject ??
          'Profil pengguna di users/$uid tidak ditemukan.';
      if (signOutOnReject) await _auth.signOut();
      onRejected?.call(msg);
      return SellerAccessResult(
        isAuthenticated: !signOutOnReject,
        isSeller: false,
        isMatrixVerified: false,
        verifiedBy: verifiedBy,
        verifiedAt: verifiedAt,
        verificationStatus: verificationStatus,
        role: roleText,
        rejectMessage: msg,
      );
    }

    if (userProfile['isActive'] == false || sellerNode?['isActive'] == false) {
      final msg = messageOnReject ?? 'Akun atau keanggotaan seller sedang dinonaktifkan.';
      if (signOutOnReject) await _auth.signOut();
      onRejected?.call(msg);
      return SellerAccessResult(
        isAuthenticated: !signOutOnReject,
        isSeller: false,
        isMatrixVerified: false,
        verifiedBy: verifiedBy,
        verifiedAt: verifiedAt,
        verificationStatus: verificationStatus,
        role: roleText,
        rejectMessage: msg,
      );
    }

    // 2. Cek blokir akses (Matrix / Seller)
    final blockedByUid =
        await _rtdbService.getMap('matrix_access_control/blocked_uids/$uid');
    final emailKey = email.replaceAll('.', ',');
    final blockedByEmail = emailKey.isNotEmpty
        ? await _rtdbService.getMap(
            'matrix_access_control/blocked_emails/$emailKey',
          )
        : null;

    final isBlocked = userProfile['isMatrixBlocked'] == true ||
        userProfile['matrixAccess'] == 'blocked' ||
        sellerNode?['isBlocked'] == true ||
        blockedByUid != null ||
        blockedByEmail != null;

    if (isBlocked) {
      final msg = messageOnReject ??
          'Akses Seller diblokir. Hubungi admin atau verifikator Matrix.';
      if (signOutOnReject) await _auth.signOut();
      onRejected?.call(msg);
      return SellerAccessResult(
        isAuthenticated: !signOutOnReject,
        isSeller: false,
        isMatrixVerified: false,
        verifiedBy: verifiedBy,
        verifiedAt: verifiedAt,
        verificationStatus: verificationStatus,
        role: roleText,
        rejectMessage: msg,
      );
    }

    // 3. Cek status / hak akses Seller
    final isSeller = rolesMap['isSeller'] == true ||
        rolesMap['isShopMember'] == true ||
        sellerRolesMap['isSeller'] == true ||
        userProfile['isSeller'] == true ||
        userProfile['hasShopAccount'] == true ||
        sellerNode != null;

    if (!isSeller) {
      final msg = messageOnReject ??
          'Akun ini belum terdaftar sebagai pekerja atau akun Seller.';
      if (signOutOnReject) await _auth.signOut();
      onRejected?.call(msg);
      return SellerAccessResult(
        isAuthenticated: true,
        isSeller: false,
        isMatrixVerified: false,
        verifiedBy: verifiedBy,
        verifiedAt: verifiedAt,
        verificationStatus: verificationStatus,
        role: roleText,
        rejectMessage: msg,
      );
    }

    // 4. Cek verifikasi Matrix (termasuk verifiedBy)
    final statusLower = (verificationStatus ?? '').toLowerCase();
    final matrixTextLower = _firstNonEmptyString([
      sellerNode?['matrixVerification'],
      sellerNode?['verifikasiMatrix'],
      userProfile['matrixVerification'],
      userProfile['verifikasiMatrix'],
    ])?.toLowerCase();

    final hasExplicitReject = statusLower == 'rejected' ||
        statusLower == 'ditolak' ||
        statusLower == 'revoked' ||
        statusLower == 'unverified';

    final isMatrixVerified = !hasExplicitReject &&
        ((verifiedBy != null && verifiedBy.isNotEmpty) ||
            userProfile['isMatrixVerified'] == true ||
            userProfile['matrixVerified'] == true ||
            userProfile['matrixApproved'] == true ||
            userProfile['matrixAccess'] == 'approved' ||
            sellerNode?['isMatrixVerified'] == true ||
            sellerNode?['matrixVerified'] == true ||
            statusLower == 'verified' ||
            statusLower == 'approved' ||
            statusLower == 'terverifikasi' ||
            matrixTextLower == 'terverifikasi' ||
            matrixTextLower == 'verified');

    if (requireMatrixVerification && !isMatrixVerified) {
      final msg = messageOnReject ??
          'Akun Seller belum terverifikasi oleh Matrix. Menunggu verifikasi dari admin/verifikator.';
      if (signOutOnReject) await _auth.signOut();
      onRejected?.call(msg);
      return SellerAccessResult(
        isAuthenticated: true,
        isSeller: true,
        isMatrixVerified: false,
        verifiedBy: verifiedBy,
        verifiedAt: verifiedAt,
        verificationStatus: verificationStatus ?? 'Menunggu Verifikasi',
        role: roleText,
        rejectMessage: msg,
      );
    }

    return SellerAccessResult(
      isAuthenticated: true,
      isSeller: true,
      isMatrixVerified: isMatrixVerified,
      verifiedBy: verifiedBy,
      verifiedAt: verifiedAt,
      verificationStatus: verificationStatus ??
          (isMatrixVerified ? 'Terverifikasi' : 'Belum'),
      role: roleText,
    );
  }

  String? _firstNonEmptyString(List<dynamic> candidates) {
    for (final item in candidates) {
      if (item is String && item.trim().isNotEmpty) {
        return item.trim();
      }
    }
    return null;
  }

  String? _formatTimestampOrString(dynamic raw) {
    if (raw == null) return null;
    if (raw is String && raw.trim().isNotEmpty) return raw.trim();
    if (raw is int) {
      final dt = DateTime.fromMillisecondsSinceEpoch(raw);
      return dt.toIso8601String();
    }
    if (raw is num) {
      final dt = DateTime.fromMillisecondsSinceEpoch(raw.toInt());
      return dt.toIso8601String();
    }
    return null;
  }
}