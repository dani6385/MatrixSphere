// matrixsphere/apps/seller_sphere/lib/navigations/seller_role_guard.dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:shared_services/shared_services.dart';

class SellerAccessResult {
  final bool isAuthenticated;
  final bool isGuestPreview;
  final bool hasShopSphereAccount;
  final bool hasShopRegistration;
  final bool isApproved;
  final bool isSellerWorker;
  final bool isMatrixVerified;
  final bool isPendingApproval;
  final String? shopId;
  final String? shopName;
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
    this.hasShopRegistration = false,
    this.isApproved = false,
    required this.isSellerWorker,
    required this.isMatrixVerified,
    this.isPendingApproval = false,
    this.shopId,
    this.shopName,
    this.workerId,
    this.verifiedBy,
    this.verifiedAt,
    this.verificationStatus,
    this.role,
    this.rejectMessage,
  });

  /// Akses penuh hanya diberikan jika:
  /// 1. Login terautentikasi dengan akun Shop Sphere aktif
  /// 2. Sudah di-approve (`isApproved` & `isMatrixVerified`) dan memiliki `shopId` resmi
  /// 3. Terdaftar aktif sebagai pekerja/pemilik pada toko `shopId` tersebut
  bool get isAllowed =>
      isAuthenticated &&
      !isGuestPreview &&
      hasShopSphereAccount &&
      isApproved &&
      isSellerWorker &&
      isMatrixVerified &&
      (shopId != null && shopId!.trim().isNotEmpty);

  /// Boleh masuk/melihat Home saat akses penuh aktif atau sedang menunggu approval
  bool get canBrowseHome => isAllowed || isPendingApproval || isGuestPreview;

  bool get isSeller => isSellerWorker;

  const SellerAccessResult.guestPreview({
    String message =
        'Anda sedang melihat area Seller Sphere dalam mode pratinjau. Login dengan akun Shop Sphere untuk akses penuh.',
  }) : isAuthenticated = false,
       isGuestPreview = true,
       hasShopSphereAccount = false,
       hasShopRegistration = false,
       isApproved = false,
       isSellerWorker = false,
       isMatrixVerified = false,
       isPendingApproval = false,
       shopId = null,
       shopName = null,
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
  final FirebaseDatabase _database;

  SellerRoleGuard({
    RtdbService? rtdbService,
    FirebaseAuth? auth,
    FirebaseDatabase? database,
  }) : _rtdbService = rtdbService ?? RtdbService(),
       _auth = auth ?? FirebaseAuth.instance,
       _database = database ?? FirebaseDatabase.instance;

  Future<Map<String, dynamic>?> _safeGetMap(String path) async {
    try {
      return await _rtdbService.getMap(path);
    } catch (e) {
      final errText = e.toString().toLowerCase();
      if (errText.contains('permission_denied') ||
          errText.contains('permission denied')) {
        return null;
      }
      rethrow;
    }
  }

  /// Mencatat node pendaftaran toko saat user mengajukan toko:
  /// - Flag pendaftaran = `true` (`hasShopRegistration: true`, `isApplyingSeller: true`, `shopRegistrationSubmitted: true`)
  /// - Status approval = `false` (`approval: false`, `isApproved: false`, `isMatrixApproved: false`, `approvalStatus: 'pending'`)
  Future<void> recordShopRegistrationSubmission({
    required String uid,
    String? email,
    String? shopName,
    String? shopId,
    Map<String, dynamic>? extraData,
  }) async {
    final nowMillis = DateTime.now().millisecondsSinceEpoch;
    final cleanShopName = (shopName ?? '').trim();
    final cleanShopId = (shopId ?? '').trim();
    final cleanEmail = (email ?? _auth.currentUser?.email ?? '').trim();

    final registrationPayload = <String, dynamic>{
      'uid': uid,
      if (cleanEmail.isNotEmpty) 'email': cleanEmail,
      if (cleanShopName.isNotEmpty) 'shopName': cleanShopName,
      if (cleanShopId.isNotEmpty) 'shopId': cleanShopId,
      'hasShopRegistration': true,
      'isApplyingSeller': true,
      'shopRegistrationSubmitted': true,
      'registration': true,
      'approval': false,
      'isApproved': false,
      'isMatrixApproved': false,
      'isMatrixVerified': false,
      'approvalStatus': 'pending',
      'verificationStatus': 'pending',
      'submittedAt': nowMillis,
      'updatedAt': nowMillis,
      ...?extraData,
    };

    final userSyncPayload = <String, dynamic>{
      'hasShopAccount': true,
      'hasShopRegistration': true,
      'isApplyingSeller': true,
      'shopRegistrationSubmitted': true,
      if (cleanShopName.isNotEmpty) 'shopName': cleanShopName,
      if (cleanShopId.isNotEmpty) 'shopId': cleanShopId,
      'approval': false,
      'isApproved': false,
      'isMatrixApproved': false,
      'approvalStatus': 'pending',
      'updatedAt': nowMillis,
    };

    await _database.ref('matrix_shop_approvals/$uid').set(registrationPayload);

    try {
      await _database.ref('users/$uid').update(userSyncPayload);
    } catch (_) {}

    try {
      await _database.ref('shop_sphere/$uid').update(userSyncPayload);
    } catch (_) {}
  }

  /// Mengembalikan `true` jika pengguna login dengan akun Shop Sphere,
  /// terdaftar sebagai pekerja/owner di toko (`shopId`), dan sudah di-approve.
  Future<bool> verifySellerAccess({
    String? messageOnReject,
    void Function(String message)? onRejected,
    bool signOutOnReject = false,
    bool requireMatrixVerification = true,
    bool allowGuestPreview = false,
  }) async {
    final result = await evaluateSellerAccess(
      messageOnReject: messageOnReject,
      onRejected: onRejected,
      signOutOnReject: signOutOnReject,
      requireMatrixVerification: requireMatrixVerification,
      allowGuestPreview: allowGuestPreview,
    );
    if (allowGuestPreview && result.isGuestPreview) {
      return true;
    }
    return requireMatrixVerification
        ? result.isAllowed
        : (result.isAuthenticated &&
              result.hasShopSphereAccount &&
              result.isSellerWorker &&
              (result.shopId != null && result.shopId!.trim().isNotEmpty));
  }

  /// Mengevaluasi pendaftaran toko (`true`/`false`), status `approval` (`true`/`false`),
  /// penerbitan `shopId`, dan keanggotaan pekerja/pemilik pada toko tersebut.
  ///
  /// Aturan utama:
  /// - Jika ada pendaftaran toko (`hasShopRegistration == true`) dan `approval == false`
  ///   (sedang menunggu approval), sesi TIDAK di-signOut agar user bisa masuk melihat status.
  /// - Jika TIDAK ada pendaftaran toko (`hasShopRegistration == false`) dan belum di-approve
  ///   sebagai penjual/pekerja aktif, maka login ditolak dan dipaksa `signOut()`.
  Future<SellerAccessResult> evaluateSellerAccess({
    String? messageOnReject,
    void Function(String message)? onRejected,
    bool signOutOnReject = false,
    bool requireMatrixVerification = true,
    bool allowGuestPreview = false,
  }) async {
    final user = _auth.currentUser;
    if (user == null || user.isAnonymous) {
      if (user != null && user.isAnonymous && signOutOnReject) {
        await _auth.signOut();
      }
      final msg =
          messageOnReject ??
          'Silakan login menggunakan akun Shop Sphere untuk mengakses fitur pekerja Seller.';
      if (!allowGuestPreview) {
        onRejected?.call(msg);
      }
      return SellerAccessResult.guestPreview(message: msg);
    }

    final uid = user.uid;
    final email = (user.email ?? '').trim().toLowerCase();

    final userProfile = await _safeGetMap('users/$uid');
    final shopSphereNode = await _safeGetMap('shop_sphere/$uid');
    final approvalNode = await _safeGetMap('matrix_shop_approvals/$uid');

    final resolvedShopId = _firstNonEmptyString([
      approvalNode?['shopId'],
      userProfile?['shopId'],
      shopSphereNode?['shopId'],
    ]);

    Map<String, dynamic>? shopNode;
    Map<String, dynamic>? workerNode;
    if (resolvedShopId != null && resolvedShopId.isNotEmpty) {
      shopNode =
          await _safeGetMap('seller_sphere/shops/$resolvedShopId') ??
          await _safeGetMap('seller_sphere/$resolvedShopId');

      workerNode =
          await _safeGetMap(
            'seller_sphere/shops/$resolvedShopId/workers/$uid',
          ) ??
          await _safeGetMap(
            'seller_sphere/shops/$resolvedShopId/staff/$uid',
          ) ??
          await _safeGetMap('seller_workers/$resolvedShopId/$uid');
    }

    final rolesMap = userProfile?['roles'] is Map
        ? Map<String, dynamic>.from(userProfile!['roles'] as Map)
        : const <String, dynamic>{};

    final workerRolesMap = workerNode?['roles'] is Map
        ? Map<String, dynamic>.from(workerNode!['roles'] as Map)
        : const <String, dynamic>{};

    final shopNameText = _firstNonEmptyString([
      shopNode?['shopName'],
      approvalNode?['shopName'],
      userProfile?['shopName'],
    ]);

    final verifiedBy = _firstNonEmptyString([
      approvalNode?['approvedBy'],
      approvalNode?['verifiedBy'],
      shopNode?['approvedBy'],
      shopNode?['verifiedBy'],
      workerNode?['verifiedBy'],
      userProfile?['verifiedBy'],
      userProfile?['diverifikasiOleh'],
    ]);

    final verifiedAt = _formatTimestampOrString(
      approvalNode?['approvedAt'] ??
          approvalNode?['verifiedAt'] ??
          shopNode?['approvedAt'] ??
          shopNode?['verifiedAt'] ??
          workerNode?['verifiedAt'] ??
          userProfile?['verifiedAt'] ??
          userProfile?['waktuVerifikasi'],
    );

    final verificationStatus = _firstNonEmptyString([
      approvalNode?['approvalStatus'],
      approvalNode?['verificationStatus'],
      shopNode?['approvalStatus'],
      userProfile?['approvalStatus'],
      userProfile?['verificationStatus'],
      userProfile?['statusVerifikasi'],
    ]);

    final roleText =
        _firstNonEmptyString([
          workerNode?['role'],
          workerNode?['position'],
          if (shopNode?['ownerUid'] == uid) 'Owner',
          userProfile?['role'],
          userProfile?['jabatan'],
        ]) ??
        'Pekerja Seller';

    // Cek flag pendaftaran toko (`true` jika user mendaftarkan tokonya)
    final hasShopRegistration =
        approvalNode?['hasShopRegistration'] == true ||
        approvalNode?['isApplyingSeller'] == true ||
        approvalNode?['shopRegistrationSubmitted'] == true ||
        approvalNode?['registration'] == true ||
        userProfile?['hasShopRegistration'] == true ||
        userProfile?['isApplyingSeller'] == true ||
        userProfile?['shopRegistrationSubmitted'] == true ||
        shopSphereNode?['hasShopRegistration'] == true ||
        shopSphereNode?['isApplyingSeller'] == true ||
        shopSphereNode?['shopRegistrationSubmitted'] == true;

    // Cek flag approval (`false` bila belum di-approve)
    final explicitApprovalFalse =
        approvalNode?['approval'] == false ||
        approvalNode?['isApproved'] == false ||
        userProfile?['approval'] == false ||
        userProfile?['isApproved'] == false ||
        shopSphereNode?['approval'] == false ||
        shopSphereNode?['isApproved'] == false;

    final statusLower = (verificationStatus ?? '').trim().toLowerCase();
    final matrixTextLower = _firstNonEmptyString([
      approvalNode?['matrixVerification'],
      shopNode?['matrixVerification'],
      userProfile?['matrixVerification'],
      userProfile?['verifikasiMatrix'],
    ])?.trim().toLowerCase();

    final hasExplicitReject =
        statusLower == 'rejected' ||
        statusLower == 'ditolak' ||
        statusLower == 'revoked' ||
        statusLower == 'unverified';

    final isPendingStatus =
        statusLower == 'pending' ||
        statusLower == 'pending_approval' ||
        statusLower == 'waiting_approval' ||
        statusLower == 'menunggu approval' ||
        statusLower == 'menunggu approval matrixsphere';

    final isApproved =
        !explicitApprovalFalse &&
        !hasExplicitReject &&
        !isPendingStatus &&
        ((verifiedBy != null && verifiedBy.isNotEmpty) ||
            approvalNode?['approval'] == true ||
            approvalNode?['isApproved'] == true ||
            approvalNode?['isMatrixApproved'] == true ||
            approvalNode?['isMatrixVerified'] == true ||
            shopNode?['isMatrixApproved'] == true ||
            shopNode?['isMatrixVerified'] == true ||
            userProfile?['approval'] == true ||
            userProfile?['isApproved'] == true ||
            userProfile?['isMatrixApproved'] == true ||
            userProfile?['isMatrixVerified'] == true ||
            userProfile?['matrixApproved'] == true ||
            userProfile?['matrixVerified'] == true ||
            userProfile?['matrixAccess'] == 'approved' ||
            statusLower == 'approved' ||
            statusLower == 'verified' ||
            statusLower == 'terverifikasi' ||
            statusLower == 'disetujui' ||
            matrixTextLower == 'approved' ||
            matrixTextLower == 'verified' ||
            matrixTextLower == 'terverifikasi');

    Future<SellerAccessResult> reject({
      required String defaultMsg,
      bool hasShopAccount = false,
      bool isWorker = false,
      bool isPending = false,
      bool forceSignOut = true,
      String? statusOverride,
    }) async {
      final msg = messageOnReject ?? defaultMsg;
      final shouldSignOut = signOutOnReject && forceSignOut && !isPending;
      if (shouldSignOut) {
        await _auth.signOut();
      }
      onRejected?.call(msg);
      return SellerAccessResult(
        isAuthenticated: !shouldSignOut,
        isGuestPreview: false,
        hasShopSphereAccount: hasShopAccount,
        hasShopRegistration: hasShopRegistration,
        isApproved: isApproved,
        isSellerWorker: isWorker,
        isMatrixVerified: isApproved,
        isPendingApproval: isPending,
        shopId: resolvedShopId,
        shopName: shopNameText,
        workerId: uid,
        verifiedBy: verifiedBy,
        verifiedAt: verifiedAt,
        verificationStatus: statusOverride ?? verificationStatus,
        role: roleText,
        rejectMessage: msg,
      );
    }

    // 1. Wajib login dengan akun Shop Sphere yang valid dan aktif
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
        forceSignOut: true,
      );
    }

    // 2. Cek blokir akses
    final blockedByUid = await _safeGetMap(
      'matrix_access_control/blocked_uids/$uid',
    );
    final emailKey = email.replaceAll('.', ',');
    final blockedByEmail = emailKey.isNotEmpty
        ? await _safeGetMap('matrix_access_control/blocked_emails/$emailKey')
        : null;

    final isBlocked =
        userProfile?['isMatrixBlocked'] == true ||
        userProfile?['matrixAccess'] == 'blocked' ||
        shopSphereNode?['isBlocked'] == true ||
        shopNode?['isBlocked'] == true ||
        workerNode?['isBlocked'] == true ||
        blockedByUid != null ||
        blockedByEmail != null;

    if (isBlocked) {
      return reject(
        defaultMsg:
            'Akses akun Shop Sphere / Seller diblokir. Hubungi admin atau verifikator.',
        hasShopAccount: true,
        forceSignOut: true,
      );
    }

    // 3. Jika user melakukan pendaftaran toko (node pendaftaran = true) dan approval = false
    //    -> sukseskan login agar bisa melihat status pengajuannya (tidak signOut).
    final isPendingShopRegistration =
        hasShopRegistration && !isApproved && !hasExplicitReject;

    if (isPendingShopRegistration) {
      return reject(
        defaultMsg:
            'Pendaftaran toko tercatat (menunggu approval). Masuk untuk memantau status pengajuan.',
        hasShopAccount: true,
        isWorker: false,
        isPending: true,
        forceSignOut: false,
        statusOverride: verificationStatus ?? 'pending',
      );
    }

    // 4. Jika TIDAK ada pengajuan pendaftaran toko dan belum di-approve -> tolak & paksa signOut
    if (!hasShopRegistration && !isApproved) {
      return reject(
        defaultMsg:
            'Tidak ada pengajuan pendaftaran toko pada akun ini. Login ditolak.',
        hasShopAccount: true,
        isWorker: false,
        isPending: false,
        forceSignOut: true,
        statusOverride: verificationStatus ?? 'no_registration',
      );
    }

    if (requireMatrixVerification && !isApproved) {
      return reject(
        defaultMsg: 'Pengajuan toko belum di-approve. Login ditolak.',
        hasShopAccount: true,
        isWorker: false,
        isPending: false,
        forceSignOut: true,
        statusOverride: verificationStatus ?? 'unapproved',
      );
    }

    if (resolvedShopId == null || resolvedShopId.isEmpty) {
      return reject(
        defaultMsg: 'Akun belum memiliki shopId resmi. Login ditolak.',
        hasShopAccount: true,
        isWorker: false,
        isPending: false,
        forceSignOut: true,
        statusOverride: verificationStatus ?? 'missing_shop_id',
      );
    }

    // 5. Wajib terdaftar dan aktif sebagai pekerja/owner pada `shopId` tersebut
    final isShopDisabled =
        shopNode?['isActive'] == false || shopNode?['isBlocked'] == true;
    final isWorkerDisabled =
        workerNode?['isActive'] == false ||
        (workerNode?['employmentStatus'] ?? '').toString().toLowerCase() ==
            'inactive' ||
        (workerNode?['status'] ?? '').toString().toLowerCase() == 'terminated';

    final isOwnerOfShop = shopNode?['ownerUid'] == uid;
    final isListedWorker =
        workerNode != null ||
        workerRolesMap['isWorker'] == true ||
        workerRolesMap['isSeller'] == true ||
        rolesMap['isSellerWorker'] == true ||
        rolesMap['isSellerStaff'] == true;

    final isSellerWorker =
        !isShopDisabled &&
        !isWorkerDisabled &&
        (isOwnerOfShop || isListedWorker);

    if (!isSellerWorker) {
      return reject(
        defaultMsg:
            'Akun ini bukan penjual atau pekerja aktif pada toko ($resolvedShopId). Login ditolak.',
        hasShopAccount: true,
        isWorker: false,
        isPending: false,
        forceSignOut: true,
      );
    }

    return SellerAccessResult(
      isAuthenticated: true,
      isGuestPreview: false,
      hasShopSphereAccount: true,
      hasShopRegistration: hasShopRegistration,
      isApproved: true,
      isSellerWorker: true,
      isMatrixVerified: true,
      isPendingApproval: false,
      shopId: resolvedShopId,
      shopName: shopNameText,
      workerId: uid,
      verifiedBy: verifiedBy,
      verifiedAt: verifiedAt,
      verificationStatus: verificationStatus ?? 'approved',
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