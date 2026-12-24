import 'package:firebase_auth/firebase_auth.dart';
import 'package:logger/logger.dart';
import 'package:shared_services/shared_services.dart';

final Logger _roleGuardLogger = Logger();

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

Future<bool> matrixRoleGuard({
  String? uid,
  bool signOutOnReject = false,
  void Function(String message)? onRejected,
  RtdbService? db,
  FirebaseAuth? auth,
}) async {
  final firebaseAuth = auth ?? FirebaseAuth.instance;
  final targetUid = (uid ?? firebaseAuth.currentUser?.uid ?? '').trim();
  if (targetUid.isEmpty) {
    onRejected?.call('Sesi login tidak ditemukan. Silakan masuk terlebih dahulu.');
    return false;
  }

  final database = db ?? rtdbService;
  const notMemberLog = 'Maaf, Anda tidak terdaftar sebagai anggota Matrix Sphere';

  try {
    final accessMap = await database.getMap('uid_access/$targetUid');
    final empId = accessMap?['matrixEmployeeId']?.toString().trim() ?? '';

    if (empId.isEmpty ||
        empId.startsWith('EMP_') ||
        empId.toUpperCase().contains('SELLER_SPHERE')) {
      _roleGuardLogger.i('$notMemberLog (uid: $targetUid, empId: $empId)');
      if (signOutOnReject) await firebaseAuth.signOut();
      onRejected?.call(
        'Akses Matrix Sphere ditolak: akun belum terdaftar sebagai anggota aktif.',
      );
      return false;
    }

    final record = await database.getMap('matrix/employees/$empId');
    final isActive = record?['active'] == true;
    final recordUid = record?['uid']?.toString().trim();
    final appKey = record?['appKey']?.toString().trim();
    final validAppKey =
        appKey == null || appKey.isEmpty || appKey == 'matrix_sphere';

    if (record == null || !isActive || recordUid != targetUid || !validAppKey) {
      _roleGuardLogger.i('$notMemberLog (uid: $targetUid, empId: $empId)');
      if (signOutOnReject) await firebaseAuth.signOut();
      onRejected?.call(
        'Akses Matrix Sphere ditolak: status kepegawaian tidak aktif atau tidak sesuai.',
      );
      return false;
    }

    return true;
  } catch (e) {
    onRejected?.call('Gagal memverifikasi akses Matrix Sphere: $e');
    return false;
  }
}

class MatrixRoleGuard {
  final RtdbService _db;
  final FirebaseAuth _auth;

  MatrixRoleGuard({RtdbService? db, FirebaseAuth? auth})
    : _db = db ?? rtdbService,
      _auth = auth ?? FirebaseAuth.instance;

  Future<bool> verifyMatrixAccess({
    String? uid,
    void Function(String message)? onRejected,
  }) {
    return matrixRoleGuard(
      uid: uid,
      signOutOnReject: false,
      onRejected: onRejected,
      db: _db,
      auth: _auth,
    );
  }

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

    String? rejectMsg;
    final allowed = await matrixRoleGuard(
      uid: user.uid,
      signOutOnReject: signOutOnReject,
      onRejected: (msg) => rejectMsg = msg,
      db: _db,
      auth: _auth,
    );

    final accessMap = await _db.getMap('uid_access/${user.uid}');
    final sellerShopsRaw = accessMap?['sellerShops'];
    final hasSellerShops = sellerShopsRaw is Map && sellerShopsRaw.isNotEmpty;
    final empId = accessMap?['matrixEmployeeId']?.toString().trim();

    String? role;
    if (allowed && empId != null && empId.isNotEmpty) {
      final record = await _db.getMap('matrix/employees/$empId');
      final rawRole = record?['role']?.toString().trim();
      role = (rawRole != null && rawRole.isNotEmpty) ? rawRole : 'matrix_staff';
    }

    return RoleGuardDecisionResult(
      isAllowed: allowed,
      role: role,
      employeeId: empId,
      isSellerWorker: hasSellerShops,
      isMatrixVerified: allowed,
      rejectMessage: allowed ? null : rejectMsg,
    );
  }
}
