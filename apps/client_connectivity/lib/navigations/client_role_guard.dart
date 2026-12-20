import 'package:firebase_auth/firebase_auth.dart';
import 'package:logger/logger.dart';
import 'package:shared_services/shared_services.dart';

class RoleGuardDecisionResult {
  final bool isAllowed;
  final String? role;
  final String? shopId;
  final String? employeeId;
  final bool isSellerWorker;
  final bool isClientVerified;
  final String? rejectMessage;

  const RoleGuardDecisionResult({
    required this.isAllowed,
    this.role,
    this.shopId,
    this.employeeId,
    this.isSellerWorker = false,
    this.isClientVerified = false,
    this.rejectMessage,
  });
}

class ClientRoleGuard {
  ClientRoleGuard({RtdbService? db, FirebaseAuth? auth, Logger? logger})
    : _db = db ?? rtdbService,
      _auth = auth ?? FirebaseAuth.instance,
      _logger = logger ?? Logger();

  final RtdbService _db;
  final FirebaseAuth _auth;
  final Logger _logger;

  static const String _notMemberLogMessage =
      'Maaf, Anda tidak terdaftar sebagai anggota Client Connect';

  Future<RoleGuardDecisionResult> evaluateClientAccess({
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

    final clientEmpId = accessMap?['clientEmployeeId']?.toString().trim();
    if (clientEmpId == null || clientEmpId.isEmpty) {
      _logger.i('$_notMemberLogMessage (uid: $uid)');
      if (signOutOnReject) {
        await _auth.signOut();
      }
      return RoleGuardDecisionResult(
        isAllowed: false,
        isSellerWorker: hasSellerShops,
        isClientVerified: false,
        rejectMessage:
            'Akses Client Connect ditolak: akun Anda belum terdaftar sebagai pekerja/anggota aktif Client Connect.',
      );
    }

    // Tolak keras jika ID merupakan ID pekerja seller (EMP_...)
    if (clientEmpId.startsWith('EMP_') ||
        clientEmpId.toUpperCase().contains('SELLER_SPHERE')) {
      _logger.i('$_notMemberLogMessage (uid: $uid, empId: $clientEmpId)');
      if (signOutOnReject) {
        await _auth.signOut();
      }
      return RoleGuardDecisionResult(
        isAllowed: false,
        employeeId: clientEmpId,
        isSellerWorker: true,
        isClientVerified: false,
        rejectMessage:
            'Akses Client Connect ditolak: ID pekerja Seller tidak dapat digunakan untuk masuk ke Client Connect.',
      );
    }

    final clientRecord = await _db.getMap('client/employees/$clientEmpId');
    final isActive = clientRecord?['active'] == true;
    final recordUid = clientRecord?['uid']?.toString().trim();
    final appKey = clientRecord?['appKey']?.toString().trim();

    final validAppKey =
        appKey == null || appKey.isEmpty || appKey == 'client_connect';

    if (clientRecord == null ||
        !isActive ||
        recordUid != uid ||
        !validAppKey) {
      _logger.i('$_notMemberLogMessage (uid: $uid, empId: $clientEmpId)');
      if (signOutOnReject) {
        await _auth.signOut();
      }
      return RoleGuardDecisionResult(
        isAllowed: false,
        employeeId: clientEmpId,
        isSellerWorker: hasSellerShops,
        isClientVerified: false,
        rejectMessage:
            'Akses Client Connect ditolak: status kepegawaian Cliect tidak aktif atau tidak sesuai dengan akun Anda.',
      );
    }

    final resolvedRole =
        clientRecord['role']?.toString().trim().isNotEmpty == true
        ? clientRecord['role'].toString().trim()
        : 'client_staff';

    return RoleGuardDecisionResult(
      isAllowed: true,
      role: resolvedRole,
      employeeId: clientEmpId,
      isSellerWorker: hasSellerShops,
      isClientVerified: true,
    );
  }
}
