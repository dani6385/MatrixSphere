import 'package:firebase_auth/firebase_auth.dart';
import 'package:logger/logger.dart';
import 'package:shared_services/shared_services.dart';

class AdminGuardDecisionResult {
  final bool isAllowed;
  final String? role;
  final String? shopId;
  final String? employeeId;
  final bool isShopSphereVerified;
  final bool isSellerSphereVerified;
  final bool isSellerWorker;
  final String? rejectMessage;

  const AdminGuardDecisionResult({
    required this.isAllowed,
    this.role,
    this.shopId,
    this.employeeId,
    this.isShopSphereVerified = false,
    this.isSellerSphereVerified = false,
    this.isSellerWorker = false,
    this.rejectMessage,
  });
}

class AdminRoleGuard {
  AdminRoleGuard({
    RtdbService? db,
    FirebaseAuth? auth,
    Logger? logger,
  })  : _db = db ?? rtdbService,
        _auth = auth ?? FirebaseAuth.instance,
        _logger = logger ?? Logger();

  final RtdbService _db;
  final FirebaseAuth _auth;
  final Logger _logger;

  Future<AdminGuardDecisionResult> evaluateAdminAccess({
    String? requestedShopId,
    String? sellerEmployeeId,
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

    // 1. Wajib terdaftar di Shop Sphere dengan uid yang cocok
    final shopSphereMap = await _db.getMap('shop_sphere/$uid');
    final shopSphereUid = shopSphereMap?['uid']?.toString().trim();
    final shopSphereStatus =
        (shopSphereMap?['status']?.toString() ?? 'active').toLowerCase();
    final isShopSphereActive = shopSphereMap != null &&
        (shopSphereUid == null || shopSphereUid.isEmpty || shopSphereUid == uid) &&
        shopSphereStatus != 'blocked' &&
        shopSphereStatus != 'suspended';

    if (!isShopSphereActive) {
      _logger.i('Akses Admin Mikrotik ditolak: belum terdaftar di shop_sphere/$uid');
      if (signOutOnReject) await _auth.signOut();
      return const AdminGuardDecisionResult(
        isAllowed: false,
        rejectMessage:
            'Akses Admin Mikrotik ditolak: akun Anda belum terdaftar aktif di Shop Sphere.',
      );
    }

    // 2. Resolusi shopId dari parameter, uid_access, atau seller_sphere
    final accessMap = await _db.getMap('uid_access/$uid');
    final resolvedShopId = _resolveShopId(
      requestedShopId: requestedShopId,
      accessMap: accessMap,
      uid: uid,
    );

    if (resolvedShopId == null || resolvedShopId.isEmpty) {
      _logger.i('Akses Admin Mikrotik ditolak: tidak ada shopId Seller Sphere (uid: $uid)');
      if (signOutOnReject) await _auth.signOut();
      return const AdminGuardDecisionResult(
        isAllowed: false,
        isShopSphereVerified: true,
        rejectMessage:
            'Akses Admin Mikrotik ditolak: akun Anda belum memiliki Seller atau shopId aktif.',
      );
    }

    // 3. Verifikasi kepemilikan / keanggotaan Seller Sphere untuk shopId tersebut
    final sellerMap = await _db.getMap('seller/$resolvedShopId');
    final sellerSphereShopMap =
        await _db.getMap('seller_sphere/shops/$resolvedShopId');

    final isOwner = sellerMap?['ownerId']?.toString().trim() == uid ||
        sellerSphereShopMap?['ownerUid']?.toString().trim() == uid ||
        _mapContainsUid(accessMap?['ownedShops'], resolvedShopId);

    final isMappedSellerShop =
        _mapContainsUid(accessMap?['sellerShops'], resolvedShopId) ||
            _mapContainsUid(sellerSphereShopMap?['workers'], uid);

    final hasSellerSphere = sellerMap != null || sellerSphereShopMap != null;
    if (!hasSellerSphere || (!isOwner && !isMappedSellerShop)) {
      _logger.i(
        'Akses Admin Mikrotik ditolak: uid $uid tidak terikat ke shopId $resolvedShopId',
      );
      if (signOutOnReject) await _auth.signOut();
      return AdminGuardDecisionResult(
        isAllowed: false,
        shopId: resolvedShopId,
        isShopSphereVerified: true,
        rejectMessage:
            'Akses Admin Mikrotik ditolak: shopId $resolvedShopId tidak terhubung dengan akun Anda.',
      );
    }

    // 4. Jika owner toko (dan bukan hanya pekerja), beri role admin scope toko
    if (isOwner && (sellerEmployeeId == null || sellerEmployeeId.trim().isEmpty)) {
      return AdminGuardDecisionResult(
        isAllowed: true,
        role: 'shop_mikrotik_admin',
        shopId: resolvedShopId,
        isShopSphereVerified: true,
        isSellerSphereVerified: true,
        isSellerWorker: false,
      );
    }

    // 5. Cek pekerja di seller/<shopId>/employees/<sellerEmployeeId>
    final cleanEmpId = (sellerEmployeeId ?? '').trim();
    if (cleanEmpId.isNotEmpty) {
      final empMap = await _db.getMap(
        'seller/$resolvedShopId/employees/$cleanEmpId',
      );
      final empUid = empMap?['uid']?.toString().trim();
      final empActive = empMap?['active'] == true;

      if (empMap == null || !empActive || empUid != uid) {
        _logger.i(
          'Akses Admin Mikrotik ditolak: pekerja seller/$resolvedShopId/employees/$cleanEmpId tidak valid',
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
              'Akses Admin Mikrotik ditolak: status pekerja Seller tidak aktif atau UID tidak cocok.',
        );
      }

      final rawRole = empMap['role']?.toString().trim().toLowerCase() ?? '';
      final resolvedWorkerRole = _mapSellerEmployeeToMikrotikRole(rawRole);

      return AdminGuardDecisionResult(
        isAllowed: true,
        role: resolvedWorkerRole,
        shopId: resolvedShopId,
        employeeId: cleanEmpId,
        isShopSphereVerified: true,
        isSellerSphereVerified: true,
        isSellerWorker: true,
      );
    }

    // Fallback jika terikat di sellerShops/workers tanpa empId eksplisit
    return AdminGuardDecisionResult(
      isAllowed: true,
      role: 'seller_mikrotik_operator',
      shopId: resolvedShopId,
      isShopSphereVerified: true,
      isSellerSphereVerified: true,
      isSellerWorker: true,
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

  bool _mapContainsUid(dynamic node, String keyOrUid) {
    if (node is Map) {
      if (node.containsKey(keyOrUid) && node[keyOrUid] != false) {
        return true;
      }
      return node.values.any((v) => v == true || v?.toString() == keyOrUid);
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
