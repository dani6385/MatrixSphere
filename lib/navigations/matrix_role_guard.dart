// lib/navigations/matrix_role_guard.dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_services/shared_services.dart';

class MatrixAccessResult {
  final bool isAllowed;
  final String? role;
  final String? rejectMessage;
  final bool hasMatrixAccount;

  const MatrixAccessResult({
    required this.isAllowed,
    this.role,
    this.rejectMessage,
    this.hasMatrixAccount = false,
  });
}

class MatrixRoleGuard {
  final RtdbService _rtdbService;
  final FirebaseAuth _auth;

  MatrixRoleGuard({RtdbService? rtdbService, FirebaseAuth? auth})
      : _rtdbService = rtdbService ?? RtdbService(),
        _auth = auth ?? FirebaseAuth.instance;

  Future<MatrixAccessResult> evaluateMatrixAccess({
    bool signOutOnReject = true,
    String? messageOnReject,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      return const MatrixAccessResult(
        isAllowed: false,
        rejectMessage: 'Sesi pengguna tidak ditemukan.',
      );
    }

    final uid = user.uid;
    final email = (user.email ?? '').trim().toLowerCase();

    try {
      // 1. Cek profil di users/$uid
      final userProfile = await _rtdbService.getMap('users/$uid');
      if (userProfile == null) {
        if (signOutOnReject) await _auth.signOut();
        return MatrixAccessResult(
          isAllowed: false,
          rejectMessage: messageOnReject ??
              'Akun ini bukan anggota Matrix Sphere atau belum terdaftar.',
        );
      }

      // 2. Cek status aktif akun
      final isActive = userProfile['isActive'] != false;
      if (!isActive) {
        if (signOutOnReject) await _auth.signOut();
        return MatrixAccessResult(
          isAllowed: false,
          rejectMessage: messageOnReject ?? 'Akun sedang dinonaktifkan.',
        );
      }

      // 3. Cek blokir eksplisit di profil user
      final isBlockedFlag =
          userProfile['isMatrixBlocked'] == true ||
          userProfile['matrixAccess'] == 'blocked';

      bool isBlockedInControl = false;
      try {
        final blockedByUid = await _rtdbService.getMap(
          'matrix_access_control/blocked_uids/$uid',
        );
        final emailKey = email.replaceAll('.', ',');
        final blockedByEmail = emailKey.isNotEmpty
            ? await _rtdbService.getMap(
                'matrix_access_control/blocked_emails/$emailKey',
              )
            : null;
        isBlockedInControl = blockedByUid != null || blockedByEmail != null;
      } catch (_) {
        // Abaikan jika path matrix_access_control dibatasi oleh RTDB rules
      }

      if (isBlockedFlag || isBlockedInControl) {
        if (signOutOnReject) await _auth.signOut();
        return MatrixAccessResult(
          isAllowed: false,
          rejectMessage: messageOnReject ??
              'Akses ke Matrix Sphere diblokir. Hubungi admin.',
        );
      }

      // 4. Cek apakah merupakan anggota/pekerja Matrix Sphere
      final rolesMap = userProfile['roles'] is Map
          ? Map<String, dynamic>.from(userProfile['roles'] as Map)
          : <String, dynamic>{};

      final isMatrixMember =
          rolesMap['isMatrixMember'] == true ||
          rolesMap['isAdmin'] == true ||
          userProfile['matrixApproved'] == true ||
          userProfile['matrixAccess'] == 'approved';

      if (!isMatrixMember) {
        if (signOutOnReject) await _auth.signOut();
        return MatrixAccessResult(
          isAllowed: false,
          rejectMessage: messageOnReject ??
              'Akun ini bukan anggota Matrix Sphere. Akses ditolak.',
        );
      }

      final resolvedRole =
          userProfile['role']?.toString() ??
          (rolesMap['isAdmin'] == true ? 'Admin' : 'MatrixMember');

      bool hasMatrixAccount = userProfile['hasMatrixAccount'] == true;
      if (!hasMatrixAccount) {
        try {
          final matrixNode = await _rtdbService.getMap('matrix_sphere/$uid');
          hasMatrixAccount = matrixNode != null;
        } catch (_) {}
      }

      return MatrixAccessResult(
        isAllowed: true,
        role: resolvedRole,
        hasMatrixAccount: hasMatrixAccount,
      );
    } on FirebaseException catch (e) {
      if (signOutOnReject) {
        try {
          await _auth.signOut();
        } catch (_) {}
      }
      if (e.code == 'permission-denied') {
        return MatrixAccessResult(
          isAllowed: false,
          rejectMessage: messageOnReject ??
              'Akun ini bukan anggota Matrix Sphere atau tidak memiliki izin akses.',
        );
      }
      return MatrixAccessResult(
        isAllowed: false,
        rejectMessage:
            messageOnReject ?? 'Gagal memverifikasi akses (${e.code}).',
      );
    }
  }

  Future<bool> verifyMatrixAccess({
    String? messageOnReject,
    void Function(String message)? onRejected,
  }) async {
    final result = await evaluateMatrixAccess(
      signOutOnReject: true,
      messageOnReject: messageOnReject,
    );
    if (!result.isAllowed) {
      onRejected?.call(result.rejectMessage ?? 'Akses ditolak.');
      return false;
    }
    return true;
  }
}
