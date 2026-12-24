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

  static const String _notMemberLogMessage =
      'Maaf, Anda tidak terdaftar sebagai anggota Matrix Sphere';

  Future<RoleGuardDecisionResult> evaluateMatrixAccess({
    bool signOutOnReject = true,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      return const RoleGuardDecisionResult(
        isAllowed: false,
        rejectMessage:
            'Sesi login tidak ditemukan. Silakan masuk terlebih dahulu.',
      );
    }

    final uid = user.uid;
    final accessMap = await _db.getMap('uid_access/$uid');

    final sellerShopsRaw = accessMap?['sellerShops'];
    final hasSellerShops = sellerShopsRaw is Map && sellerShopsRaw.isNotEmpty;

    final matrixEmpId = accessMap?['matrixEmployeeId']?.toString().trim();
    if (matrixEmpId == null || matrixEmpId.isEmpty) {
      _logger.i('$_notMemberLogMessage (uid: $uid)');
      if (signOutOnReject) {
        await _auth.signOut();
      }
      return RoleGuardDecisionResult(
        isAllowed: false,
        isSellerWorker: hasSellerShops,
        isMatrixVerified: false,
        rejectMessage:
            'Akses Matrix Sphere ditolak: akun Anda belum terdaftar sebagai pekerja/anggota aktif Matrix Sphere.',
      );
    }

    // Tolak keras jika ID merupakan ID pekerja seller (EMP_...)
    if (matrixEmpId.startsWith('EMP_') ||
        matrixEmpId.toUpperCase().contains('SELLER_SPHERE')) {
      _logger.i('$_notMemberLogMessage (uid: $uid, empId: $matrixEmpId)');
      if (signOutOnReject) {
        await _auth.signOut();
      }
      return RoleGuardDecisionResult(
        isAllowed: false,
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

    if (matrixRecord == null || !isActive || recordUid != uid || !validAppKey) {
      _logger.i('$_notMemberLogMessage (uid: $uid, empId: $matrixEmpId)');
      if (signOutOnReject) {
        await _auth.signOut();
      }
      return RoleGuardDecisionResult(
        isAllowed: false,
        employeeId: matrixEmpId,
        isSellerWorker: hasSellerShops,
        isMatrixVerified: false,
        rejectMessage:
            'Akses Matrix Sphere ditolak: status kepegawaian Matrix tidak aktif atau tidak sesuai dengan akun Anda.',
      );
    }

    final resolvedRole =
        matrixRecord['role']?.toString().trim().isNotEmpty == true
        ? matrixRecord['role'].toString().trim()
        : 'matrix_staff';

    return RoleGuardDecisionResult(
      isAllowed: true,
      role: resolvedRole,
      employeeId: matrixEmpId,
      isSellerWorker: hasSellerShops,
      isMatrixVerified: true,
    );
  }

  Future<bool> verifyMatrixAccess({
    void Function(String message)? onRejected,
  }) async {
    try {
      final result = await evaluateMatrixAccess(signOutOnReject: false);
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
}
