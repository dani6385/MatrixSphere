// matrixsphere/apps/seller_sphere/lib/navigations/seller_role_guard.dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_services/shared_services.dart';

class SellerAccessResult {
  final bool isAuthenticated;
  final bool isGuestPreview;
  final bool hasShopSphereAccount;
  final bool isSellerWorker;
  final bool isMatrixVerified;
  final String? sellerId;
  final String? workerId;
  final String? verifiedBy;
  final String? verifiedAt;
  final String? verificationStatus;
  final String? role;
  final String? rejectMessage;

  const SellerAccessResult({
    required this.isAuthenticated,
    this.isGuestPreview = false,
    required this.hasShopSphereAccount,
    required this.isSellerWorker,
    required this.isMatrixVerified,
    this.sellerId,
    this.workerId,
    this.verifiedBy,
    this.verifiedAt,
    this.verificationStatus,
    this.role,
    this.rejectMessage,
  });

  /// Akses penuh pekerja Seller (login Shop Sphere + pekerja aktif + approved Matrix)
  bool get isAllowed =>
      isAuthenticated &&
      !isGuestPreview &&
      hasShopSphereAccount &&
      isSellerWorker &&
      isMatrixVerified;

  /// Boleh melihat-lihat Home & area preview tanpa login
  bool get canBrowseHome => isAllowed || isGuestPreview;

  bool get isSeller => isSellerWorker;

  const SellerAccessResult.guestPreview({
    String message =
        'Anda sedang melihat area Seller Sphere dalam mode pratinjau (tamu). Login dengan akun Shop Sphere untuk akses penuh.',
  }) : isAuthenticated = false,
       isGuestPreview = true,
       hasShopSphereAccount = false,
       isSellerWorker = false,
       isMatrixVerified = false,
       sellerId = null,
       workerId = null,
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

  /// Mengembalikan `true` jika pengguna login dengan akun Shop Sphere,
  /// terdaftar sebagai pekerja di Seller, dan sudah di-approve oleh Matrix.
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
        : (result.isAuthenticated &&
              result.hasShopSphereAccount &&
              result.isSellerWorker);
  }

  /// Mengevaluasi akun Shop Sphere, status pekerja Seller, dan approval Matrix.
  Future<SellerAccessResult> evaluateSellerAccess({
    String? messageOnReject,
    void Function(String message)? onRejected,
    bool signOutOnReject = false,
    bool requireMatrixVerification = true,
  }) async {
    final user = _auth.currentUser;
    if (user == null || user.isAnonymous) {
      if (user != null && user.isAnonymous && signOutOnReject) {
        await _auth.signOut();
      }
      final msg =
          messageOnReject ??
          'Silakan login menggunakan akun Shop Sphere untuk mengakses fitur pekerja Seller.';
      onRejected?.call(msg);
      return SellerAccessResult.guestPreview(message: msg);
    }

    final uid = user.uid;
    final email = (user.email ?? '').trim().toLowerCase();

    // Ambil data profil umum, akun Shop Sphere, dan keanggotaan pekerja Seller
    final userProfile = await _rtdbService.getMap('users/$uid');
    final shopSphereNode = await _rtdbService.getMap('shop_sphere/$uid');
    final sellerNode = await _rtdbService.getMap('seller_sphere/$uid');

    // Jika worker terhubung ke toko induk tertentu (sellerId / shopId),
    // baca juga node pekerja di bawah toko induk tersebut
    final targetSellerId = _firstNonEmptyString([
      sellerNode?['sellerId'],
      sellerNode?['shopId'],
      sellerNode?['storeId'],
      userProfile?['sellerId'],
      userProfile?['shopId'],
      shopSphereNode?['sellerId'],
    ]);

    Map<String, dynamic>? shopWorkerNode;
    if (targetSellerId != null && targetSellerId.isNotEmpty) {
      shopWorkerNode =
          await _rtdbService.getMap(
            'seller_sphere/$targetSellerId/workers/$uid',
          ) ??
          await _rtdbService.getMap('seller_workers/$targetSellerId/$uid');
    }

    final rolesMap = userProfile?['roles'] is Map
        ? Map<String, dynamic>.from(userProfile!['roles'] as Map)
        : const <String, dynamic>{};

    final sellerRolesMap = sellerNode?['roles'] is Map
        ? Map<String, dynamic>.from(sellerNode!['roles'] as Map)
        : const <String, dynamic>{};

    final workerRolesMap = shopWorkerNode?['roles'] is Map
        ? Map<String, dynamic>.from(shopWorkerNode!['roles'] as Map)
        : const <String, dynamic>{};

    final verifiedBy = _firstNonEmptyString([
      shopWorkerNode?['verifiedBy'],
      shopWorkerNode?['approvedBy'],
      sellerNode?['verifiedBy'],
      sellerNode?['approvedBy'],
      sellerNode?['diverifikasiOleh'],
      userProfile?['verifiedBy'],
      userProfile?['diverifikasiOleh'],
    ]);

    final verifiedAt = _formatTimestampOrString(
      shopWorkerNode?['verifiedAt'] ??
          shopWorkerNode?['approvedAt'] ??
          sellerNode?['verifiedAt'] ??
          sellerNode?['waktuVerifikasi'] ??
          userProfile?['verifiedAt'] ??
          userProfile?['waktuVerifikasi'],
    );

    final verificationStatus = _firstNonEmptyString([
      shopWorkerNode?['verificationStatus'],
      shopWorkerNode?['approvalStatus'],
      sellerNode?['verificationStatus'],
      sellerNode?['approvalStatus'],
      sellerNode?['statusVerifikasi'],
      userProfile?['verificationStatus'],
      userProfile?['statusVerifikasi'],
    ]);

    final roleText =
        _firstNonEmptyString([
          shopWorkerNode?['role'],
          shopWorkerNode?['position'],
          sellerNode?['role'],
          sellerNode?['jabatan'],
          userProfile?['role'],
          userProfile?['jabatan'],
        ]) ??
        'Pekerja Seller';

    Future<SellerAccessResult> reject({
      required String defaultMsg,
      bool hasShopAccount = false,
      bool isWorker = false,
      bool isVerified = false,
      String? statusOverride,
    }) async {
      final msg = messageOnReject ?? defaultMsg;
      if (signOutOnReject) {
        await _auth.signOut();
      }
      onRejected?.call(msg);
      return SellerAccessResult(
        isAuthenticated: !signOutOnReject,
        hasShopSphereAccount: hasShopAccount,
        isSellerWorker: isWorker,
        isMatrixVerified: isVerified,
        sellerId: targetSellerId,
        workerId: uid,
        verifiedBy: verifiedBy,
        verifiedAt: verifiedAt,
        verificationStatus: statusOverride ?? verificationStatus,
        role: roleText,
        rejectMessage: msg,
      );
    }

    // 1. Wajib memiliki profil & akun Shop Sphere yang valid dan aktif
    final hasValidAuthProvider =
        email.isNotEmpty ||
        user.providerData.any(
          (p) => p.providerId == 'password' || p.providerId == 'google.com',
        );

    final hasShopSphereAccount =
        hasValidAuthProvider &&
        (shopSphereNode != null ||
            userProfile?['hasShopAccount'] == true ||
            userProfile?['hasShopSphereAccount'] == true ||
            userProfile?['shopSphereUid'] == uid ||
            rolesMap['isShopMember'] == true ||
            rolesMap['isShopSphereUser'] == true);

    if (!hasShopSphereAccount ||
        shopSphereNode?['isActive'] == false ||
        userProfile?['isActive'] == false) {
      return reject(
        defaultMsg:
            'Login wajib menggunakan akun Shop Sphere yang terdaftar dan aktif.',
        hasShopAccount: false,
      );
    }

    // 2. Cek blokir akses dari Matrix / Shop Sphere / Seller
    final blockedByUid = await _rtdbService.getMap(
      'matrix_access_control/blocked_uids/$uid',
    );
    final emailKey = email.replaceAll('.', ',');
    final blockedByEmail = emailKey.isNotEmpty
        ? await _rtdbService.getMap(
            'matrix_access_control/blocked_emails/$emailKey',
          )
        : null;

    final isBlocked =
        userProfile?['isMatrixBlocked'] == true ||
        userProfile?['matrixAccess'] == 'blocked' ||
        shopSphereNode?['isBlocked'] == true ||
        sellerNode?['isBlocked'] == true ||
        shopWorkerNode?['isBlocked'] == true ||
        blockedByUid != null ||
        blockedByEmail != null;

    if (isBlocked) {
      return reject(
        defaultMsg:
            'Akses akun Shop Sphere / Seller Anda diblokir. Hubungi admin atau verifikator Matrix.',
        hasShopAccount: true,
      );
    }

    // 3. Wajib terdaftar dan aktif sebagai pekerja yang bekerja di Seller
    final isWorkerDisabled =
        sellerNode?['isActive'] == false ||
        shopWorkerNode?['isActive'] == false ||
        (sellerNode?['employmentStatus'] ?? '').toString().toLowerCase() ==
            'inactive' ||
        (shopWorkerNode?['status'] ?? '').toString().toLowerCase() ==
            'terminated';

    final isSellerWorker =
        !isWorkerDisabled &&
        (shopWorkerNode != null ||
            sellerNode != null ||
            rolesMap['isSellerWorker'] == true ||
            rolesMap['isSellerStaff'] == true ||
            rolesMap['isSeller'] == true ||
            sellerRolesMap['isWorker'] == true ||
            sellerRolesMap['isSeller'] == true ||
            workerRolesMap['isWorker'] == true ||
            userProfile?['isSellerWorker'] == true ||
            userProfile?['isSeller'] == true);

    if (!isSellerWorker) {
      return reject(
        defaultMsg:
            'Akun Shop Sphere ini tidak terdaftar sebagai pekerja aktif di Seller.',
        hasShopAccount: true,
        isWorker: false,
      );
    }

    // 4. Wajib sudah di-approve oleh Matrix
    final statusLower = (verificationStatus ?? '').toLowerCase();
    final matrixTextLower = _firstNonEmptyString([
      shopWorkerNode?['matrixVerification'],
      sellerNode?['matrixVerification'],
      sellerNode?['verifikasiMatrix'],
      userProfile?['matrixVerification'],
      userProfile?['verifikasiMatrix'],
    ])?.toLowerCase();

    final hasExplicitReject =
        statusLower == 'rejected' ||
        statusLower == 'ditolak' ||
        statusLower == 'revoked' ||
        statusLower == 'unverified' ||
        statusLower == 'pending';

    final isMatrixVerified =
        !hasExplicitReject &&
        ((verifiedBy != null && verifiedBy.isNotEmpty) ||
            shopWorkerNode?['isMatrixApproved'] == true ||
            shopWorkerNode?['isMatrixVerified'] == true ||
            sellerNode?['isMatrixApproved'] == true ||
            sellerNode?['isMatrixVerified'] == true ||
            sellerNode?['matrixApproved'] == true ||
            sellerNode?['matrixVerified'] == true ||
            userProfile?['isMatrixApproved'] == true ||
            userProfile?['isMatrixVerified'] == true ||
            userProfile?['matrixApproved'] == true ||
            userProfile?['matrixVerified'] == true ||
            userProfile?['matrixAccess'] == 'approved' ||
            sellerNode?['matrixAccess'] == 'approved' ||
            statusLower == 'approved' ||
            statusLower == 'verified' ||
            statusLower == 'terverifikasi' ||
            statusLower == 'disetujui' ||
            matrixTextLower == 'approved' ||
            matrixTextLower == 'verified' ||
            matrixTextLower == 'terverifikasi');

    if (requireMatrixVerification && !isMatrixVerified) {
      return reject(
        defaultMsg:
            'Akun pekerja Seller belum di-approve oleh Matrix. Menunggu persetujuan admin/verifikator.',
        hasShopAccount: true,
        isWorker: true,
        isVerified: false,
        statusOverride: verificationStatus ?? 'Menunggu Approval Matrix',
      );
    }

    return SellerAccessResult(
      isAuthenticated: true,
      hasShopSphereAccount: true,
      isSellerWorker: true,
      isMatrixVerified: isMatrixVerified,
      sellerId: targetSellerId,
      workerId: uid,
      verifiedBy: verifiedBy,
      verifiedAt: verifiedAt,
      verificationStatus:
          verificationStatus ??
          (isMatrixVerified ? 'Approved by Matrix' : 'Pending'),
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
      return DateTime.fromMillisecondsSinceEpoch(raw).toIso8601String();
    }
    if (raw is num) {
      return DateTime.fromMillisecondsSinceEpoch(raw.toInt()).toIso8601String();
    }
    return null;
  }
}
