// D:/matrixsphere/apps/admin_mikrotik/lib/navigations/admin_role_guard.dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:logger/logger.dart';
import 'package:shared_services/shared_services.dart';

class AdminGuardDecisionResult {
  final bool isAllowed;
  final String? role;
  final String? shopId;
  final String? employeeId;
  final String? salesAccountId;
  final bool canUploadVoucherSales;
  final bool isShopSphereVerified;
  final bool isSellerSphereVerified;
  final bool isSellerWorker;
  final String? rejectMessage;

  const AdminGuardDecisionResult({
    required this.isAllowed,
    this.role,
    this.shopId,
    this.employeeId,
    this.salesAccountId,
    this.canUploadVoucherSales = false,
    this.isShopSphereVerified = false,
    this.isSellerSphereVerified = false,
    this.isSellerWorker = false,
    this.rejectMessage,
  });
}

class AdminRoleGuard {
  AdminRoleGuard({RtdbService? db, FirebaseAuth? auth, Logger? logger})
    : _db = db ?? rtdbService,
      _auth = auth ?? FirebaseAuth.instance,
      _logger = logger ?? Logger();

  final RtdbService _db;
  final FirebaseAuth _auth;
  final Logger _logger;

  Future<AdminGuardDecisionResult> evaluateAdminAccess({
    String? requestedShopId,
    String? sellerEmployeeId,
    String? requestedSalesAccountId,
    bool requireVoucherUploadPermission = true,
    bool signOutOnReject = false,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      return const AdminGuardDecisionResult(
        isAllowed: false,
        rejectMessage:
            'Sesi login tidak ditemukan. Silakan masuk terlebih dahulu.',
      );
    }

    final uid = user.uid;

    // 1. Wajib terdaftar di Shop Sphere dengan uid yang cocok & status aktif
    final shopSphereMap = await _db.getMap('shop_sphere/$uid');
    final shopSphereUid = shopSphereMap?['uid']?.toString().trim();
    final shopSphereStatus = (shopSphereMap?['status']?.toString() ?? 'active')
        .toLowerCase();
    final isShopSphereActive =
        shopSphereMap != null &&
        (shopSphereUid == null ||
            shopSphereUid.isEmpty ||
            shopSphereUid == uid) &&
        shopSphereStatus != 'blocked' &&
        shopSphereStatus != 'suspended';

    if (!isShopSphereActive) {
      _logger.i(
        'Akses Admin ditolak: UID $uid belum terdaftar aktif di shop_sphere',
      );
      if (signOutOnReject) await _auth.signOut();
      return const AdminGuardDecisionResult(
        isAllowed: false,
        rejectMessage:
            'Akses ditolak: UID Anda belum terdaftar aktif di Shop Sphere.',
      );
    }

    // 2. Resolusi shopId dari parameter, uid_access, atau sesi aktif
    final accessMap = await _db.getMap('uid_access/$uid');
    final resolvedShopId = _resolveShopId(
      requestedShopId: requestedShopId,
      accessMap: accessMap,
      uid: uid,
    );

    if (resolvedShopId == null || resolvedShopId.isEmpty) {
      _logger.i('Akses Admin ditolak: tidak ada shopId untuk UID $uid');
      if (signOutOnReject) await _auth.signOut();
      return const AdminGuardDecisionResult(
        isAllowed: false,
        isShopSphereVerified: true,
        rejectMessage: 'Akses ditolak: akun Anda belum memiliki shopId aktif.',
      );
    }

    // 3. Verifikasi kepemilikan / keanggotaan toko pada shopId tersebut
    final sellerMap = await _db.getMap('seller/$resolvedShopId');
    final sellerSphereShopMap = await _db.getMap(
      'seller_sphere/shops/$resolvedShopId',
    );

    final isOwner =
        sellerMap?['ownerId']?.toString().trim() == uid ||
        sellerSphereShopMap?['ownerUid']?.toString().trim() == uid ||
        _mapContainsKeyOrValue(accessMap?['ownedShops'], resolvedShopId);

    final isMappedSellerShop =
        _mapContainsKeyOrValue(accessMap?['sellerShops'], resolvedShopId) ||
        _mapContainsKeyOrValue(sellerSphereShopMap?['workers'], uid);

    final hasSellerSphere = sellerMap != null || sellerSphereShopMap != null;
    if (!hasSellerSphere || (!isOwner && !isMappedSellerShop)) {
      _logger.i(
        'Akses Admin ditolak: UID $uid tidak terikat ke shopId $resolvedShopId',
      );
      if (signOutOnReject) await _auth.signOut();
      return AdminGuardDecisionResult(
        isAllowed: false,
        shopId: resolvedShopId,
        isShopSphereVerified: true,
        rejectMessage:
            'Akses ditolak: shopId $resolvedShopId tidak terhubung dengan akun Anda.',
      );
    }

    // 4. Cek status pekerja jika sellerEmployeeId diberikan
    final cleanEmpId = (sellerEmployeeId ?? '').trim();
    String resolvedRole = 'shop_mikrotik_admin';
    bool isSellerWorker = false;

    if (cleanEmpId.isNotEmpty) {
      isSellerWorker = true;
      final empMap = await _db.getMap(
        'seller/$resolvedShopId/employees/$cleanEmpId',
      );
      final empUid = empMap?['uid']?.toString().trim();
      final empActive = empMap?['active'] == true;

      if (empMap == null || !empActive || empUid != uid) {
        _logger.i(
          'Akses Admin ditolak: pekerja seller/$resolvedShopId/employees/$cleanEmpId tidak valid',
        );
        if (signOutOnReject) await _auth.signOut();
        return AdminGuardDecisionResult(
          isAllowed: false,
          shopId: resolvedShopId,
          employeeId: cleanEmpId,
          isShopSphereVerified: true,
          isSellerSphereVerified: true,
          isSellerWorker: true,
          rejectMessage:
              'Akses ditolak: status pekerja tidak aktif atau UID tidak cocok.',
        );
      }

      final rawRole = empMap['role']?.toString().trim().toLowerCase() ?? '';
      resolvedRole = _mapSellerEmployeeToMikrotikRole(rawRole);
    } else if (!isOwner) {
      isSellerWorker = true;
      resolvedRole = 'seller_mikrotik_operator';
    }

    // 5. Verifikasi akun penjualan untuk upload penjualan voucher
    final salesValidation = await _resolveAndVerifySalesAccount(
      uid: uid,
      shopId: resolvedShopId,
      isOwner: isOwner,
      requestedSalesAccountId: requestedSalesAccountId,
      sellerMap: sellerMap,
      accessMap: accessMap,
    );

    if (requireVoucherUploadPermission && !salesValidation.isValid) {
      _logger.i(
        'Akses Admin ditolak: tidak ada akun penjualan valid untuk upload voucher (uid: $uid, shopId: $resolvedShopId)',
      );
      if (signOutOnReject) await _auth.signOut();
      return AdminGuardDecisionResult(
        isAllowed: false,
        role: resolvedRole,
        shopId: resolvedShopId,
        employeeId: cleanEmpId.isEmpty ? null : cleanEmpId,
        salesAccountId: salesValidation.salesAccountId,
        canUploadVoucherSales: false,
        isShopSphereVerified: true,
        isSellerSphereVerified: true,
        isSellerWorker: isSellerWorker,
        rejectMessage:
            salesValidation.rejectMessage ??
            'Akses ditolak: akun penjualan untuk upload voucher belum terdaftar atau tidak aktif.',
      );
    }

    return AdminGuardDecisionResult(
      isAllowed: true,
      role: resolvedRole,
      shopId: resolvedShopId,
      employeeId: cleanEmpId.isEmpty ? null : cleanEmpId,
      salesAccountId: salesValidation.salesAccountId,
      canUploadVoucherSales: salesValidation.isValid,
      isShopSphereVerified: true,
      isSellerSphereVerified: true,
      isSellerWorker: isSellerWorker,
    );
  }

  Future<_SalesAccountCheckResult> _resolveAndVerifySalesAccount({
    required String uid,
    required String shopId,
    required bool isOwner,
    required String? requestedSalesAccountId,
    required Map<dynamic, dynamic>? sellerMap,
    required Map<dynamic, dynamic>? accessMap,
  }) async {
    final candidates = <String>[];

    void addCandidate(dynamic raw) {
      final val = raw?.toString().trim();
      if (val != null && val.isNotEmpty && !candidates.contains(val)) {
        candidates.add(val);
      }
    }

    addCandidate(requestedSalesAccountId);
    addCandidate(accessMap?['salesAccountId']);
    addCandidate(sellerMap?['salesAccountId']);

    final salesAccountsNode = accessMap?['salesAccounts'];
    if (salesAccountsNode is Map) {
      salesAccountsNode.forEach((key, value) {
        if (value != false) addCandidate(key);
      });
    }

    // Cek kandidat akun penjualan eksplisit di RTDB
    for (final accountId in candidates) {
      final accountMap = await _db.getMap('sales_accounts/$accountId');
      if (accountMap == null) continue;

      final status = (accountMap['status']?.toString() ?? 'active')
          .toLowerCase();
      final isActive =
          accountMap['active'] != false &&
          status != 'inactive' &&
          status != 'blocked' &&
          status != 'suspended';
      final accountShopId = accountMap['shopId']?.toString().trim();
      final accountUid = accountMap['uid']?.toString().trim();
      final canUpload =
          accountMap['canUploadVoucherSales'] != false &&
          accountMap['canUploadVoucher'] != false;

      final matchesShop =
          accountShopId == null ||
          accountShopId.isEmpty ||
          accountShopId == shopId;
      final matchesUser = isOwner || accountUid == uid;

      if (isActive && matchesShop && matchesUser && canUpload) {
        return _SalesAccountCheckResult(
          isValid: true,
          salesAccountId: accountId,
        );
      }
    }

    // Fallback: cek mapping akun penjualan langsung di bawah toko
    final shopSalesMap = await _db.getMap('seller/$shopId/sales_accounts/$uid');
    if (shopSalesMap != null) {
      final isActive = shopSalesMap['active'] != false;
      final canUpload =
          shopSalesMap['canUploadVoucherSales'] != false &&
          shopSalesMap['canUploadVoucher'] != false;
      if (isActive && canUpload) {
        final accId =
            shopSalesMap['accountId']?.toString().trim().isNotEmpty == true
            ? shopSalesMap['accountId'].toString().trim()
            : uid;
        return _SalesAccountCheckResult(isValid: true, salesAccountId: accId);
      }
    }

    // Owner toko dengan status toko aktif dapat menggunakan shopId sebagai referensi akun penjualan
    final sellerStatus = (sellerMap?['status']?.toString() ?? 'active')
        .toLowerCase();
    if (isOwner &&
        sellerMap != null &&
        sellerStatus != 'blocked' &&
        sellerStatus != 'suspended') {
      return _SalesAccountCheckResult(
        isValid: true,
        salesAccountId: 'shop:$shopId',
      );
    }

    return const _SalesAccountCheckResult(
      isValid: false,
      rejectMessage:
          'Akses ditolak: akun belum memiliki akun penjualan aktif untuk mengunggah penjualan voucher.',
    );
  }

  String? _resolveShopId({
    required String? requestedShopId,
    required Map<dynamic, dynamic>? accessMap,
    required String uid,
  }) {
    final req = (requestedShopId ?? '').trim();
    if (req.isNotEmpty) return req;

    for (final key in const ['ownedShops', 'sellerShops']) {
      final raw = accessMap?[key];
      if (raw is Map && raw.isNotEmpty) {
        final firstKey = raw.keys.first?.toString().trim();
        if (firstKey != null && firstKey.isNotEmpty) return firstKey;
      }
    }

    final sessionShop = (matrixSessionAuth.shopId ?? '').trim();
    if (sessionShop.isNotEmpty) return sessionShop;

    _logger.d('Tidak ada shopId di uid_access/$uid maupun sesi aktif');
    return null;
  }

  bool _mapContainsKeyOrValue(dynamic node, String keyOrValue) {
    if (node is Map) {
      if (node.containsKey(keyOrValue) && node[keyOrValue] != false) {
        return true;
      }
      return node.values.any((v) => v == true || v?.toString() == keyOrValue);
    }
    return false;
  }

  String _mapSellerEmployeeToMikrotikRole(String rawRole) {
    switch (rawRole) {
      case 'owner':
      case 'admin':
      case 'manager':
        return 'shop_mikrotik_admin';
      case 'viewer':
      case 'readonly':
        return 'seller_mikrotik_viewer';
      default:
        return 'seller_mikrotik_operator';
    }
  }
}

class _SalesAccountCheckResult {
  final bool isValid;
  final String? salesAccountId;
  final String? rejectMessage;

  const _SalesAccountCheckResult({
    required this.isValid,
    this.salesAccountId,
    this.rejectMessage,
  });
}
