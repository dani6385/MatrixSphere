import 'package:firebase_auth/firebase_auth.dart';
import 'package:logger/logger.dart';
import 'package:shared_services/shared_services.dart';

class RoleGuardDecisionResult {
  final bool isAllowed;
  final String? role;
  final String? shopId;
  final String? employeeId;
  final bool isSellerWorker;
  final bool isMatrixVerified;
  final String? rejectMessage;

  const RoleGuardDecisionResult({
    required this.isAllowed,
    this.role,
    this.shopId,
    this.employeeId,
    this.isSellerWorker = false,
    this.isMatrixVerified = false,
    this.rejectMessage,
  });
}

class MatrixRoleGuard {
  MatrixRoleGuard({RtdbService? db, FirebaseAuth? auth, Logger? logger})
      : _db = db ?? rtdbService,
        _auth = auth ?? FirebaseAuth.instance,
        _logger = logger ?? Logger();

  final RtdbService _db;
  final FirebaseAuth _auth;
  final Logger _logger;

  static final MatrixRoleGuard instance = MatrixRoleGuard();

  static const String _notMemberLogMessage =
      'Maaf, Anda tidak terdaftar sebagai anggota Matrix Sphere';

  Future<RoleGuardDecisionResult> evaluateMatrixAccess({
    String? uid,
    bool signOutOnReject = true,
  }) async {
    final currentUser = _auth.currentUser;
    final targetUid = (uid ?? currentUser?.uid ?? '').trim();

    if (targetUid.isEmpty) {
      return const RoleGuardDecisionResult(
        isAllowed: false,
        rejectMessage:
            'Sesi login tidak ditemukan. Silakan masuk terlebih dahulu.',
      );
    }

    final shouldSignOutOnReject =
        signOutOnReject && currentUser != null && currentUser.uid == targetUid;

    final accessMap = await _db.getMap('uid_access/$targetUid');

    final sellerShopsRaw = accessMap?['sellerShops'];
    final hasSellerShops = sellerShopsRaw is Map && sellerShopsRaw.isNotEmpty;
    final primaryShopId = accessMap?['primaryShopId']?.toString().trim();
    final shopId =
        (primaryShopId != null && primaryShopId.isNotEmpty) ? primaryShopId : null;

    if (accessMap?['matrixActive'] != true) {
      _logger.i('$_notMemberLogMessage (uid: $targetUid, inactive)');
      if (shouldSignOutOnReject) {
        await _auth.signOut();
      }
      return RoleGuardDecisionResult(
        isAllowed: false,
        shopId: shopId,
        isSellerWorker: hasSellerShops,
        isMatrixVerified: false,
        rejectMessage:
            'Akses Matrix Sphere ditolak: status matrixActive belum aktif.',
      );
    }

    final matrixEmpId = accessMap?['matrixEmployeeId']?.toString().trim();
    if (matrixEmpId == null || matrixEmpId.isEmpty) {
      _logger.i('$_notMemberLogMessage (uid: $targetUid)');
      if (shouldSignOutOnReject) {
        await _auth.signOut();
      }
      return RoleGuardDecisionResult(
        isAllowed: false,
        shopId: shopId,
        isSellerWorker: hasSellerShops,
        isMatrixVerified: false,
        rejectMessage:
            'Akses Matrix Sphere ditolak: akun Anda belum terdaftar sebagai pekerja/anggota aktif Matrix Sphere.',
      );
    }

    // Tolak keras jika ID merupakan ID pekerja seller (EMP_...)
    if (matrixEmpId.startsWith('EMP_') ||
        matrixEmpId.toUpperCase().contains('SELLER_SPHERE')) {
      _logger.i('$_notMemberLogMessage (uid: $targetUid, empId: $matrixEmpId)');
      if (shouldSignOutOnReject) {
        await _auth.signOut();
      }
      return RoleGuardDecisionResult(
        isAllowed: false,
        shopId: shopId,
        employeeId: matrixEmpId,
        isSellerWorker: true,
        isMatrixVerified: false,
        rejectMessage:
            'Akses Matrix Sphere ditolak: ID pekerja Seller tidak dapat digunakan untuk masuk ke Matrix Sphere.',
      );
    }

    final matrixRecord = await _db.getMap('matrix/employees/$matrixEmpId');
    final isActive = matrixRecord?['active'] == true;
    final recordUid = matrixRecord?['uid']?.toString().trim();
    final appKey = matrixRecord?['appKey']?.toString().trim();

    final validAppKey =
        appKey == null || appKey.isEmpty || appKey == 'matrix_sphere';

    if (matrixRecord == null ||
        !isActive ||
        recordUid != targetUid ||
        !validAppKey) {
      _logger.i('$_notMemberLogMessage (uid: $targetUid, empId: $matrixEmpId)');
      if (shouldSignOutOnReject) {
        await _auth.signOut();
      }
      return RoleGuardDecisionResult(
        isAllowed: false,
        shopId: shopId,
        employeeId: matrixEmpId,
        isSellerWorker: hasSellerShops,
        isMatrixVerified: false,
        rejectMessage:
            'Akses Matrix Sphere ditolak: status kepegawaian Matrix tidak aktif atau tidak sesuai dengan akun Anda.',
      );
    }

    final rawRole = matrixRecord['role']?.toString().trim();
    final resolvedRole =
        (rawRole != null && rawRole.isNotEmpty) ? rawRole : 'matrix_staff';

    return RoleGuardDecisionResult(
      isAllowed: true,
      role: resolvedRole,
      shopId: shopId,
      employeeId: matrixEmpId,
      isSellerWorker: hasSellerShops,
      isMatrixVerified: true,
    );
  }

  Future<bool> verifyMatrixAccess({
    String? uid,
    void Function(String message)? onRejected,
  }) async {
    try {
      final result = await evaluateMatrixAccess(
        uid: uid,
        signOutOnReject: false,
      );
      if (!result.isAllowed) {
        onRejected?.call(
          result.rejectMessage ?? 'Akun tidak memiliki akses ke Matrix Sphere.',
        );
      }
      return result.isAllowed;
    } catch (e) {
      onRejected?.call('Gagal memverifikasi akses Matrix Sphere: $e');
      return false;
    }
  }

  Future<RoleGuardDecisionResult> syncFromUid({
    String? uid,
    bool signOutOnReject = false,
  }) async {
    final targetUid = (uid ?? _auth.currentUser?.uid ?? '').trim();
    final result = await evaluateMatrixAccess(
      uid: targetUid.isNotEmpty ? targetUid : null,
      signOutOnReject: signOutOnReject,
    );
    if (result.isAllowed && targetUid.isNotEmpty) {
      await UnifiedService.instance.bindUser(
        targetUid,
        app: MatrixAppSource.matrixSphere,
      );
      await UnifiedService.instance.setUserContext(
        appKey: MatrixAppSource.matrixSphere.key,
        appLabel: MatrixAppSource.matrixSphere.label,
        uid: targetUid,
      );
    }
    return result;
  }
}
