// lib/navigations/seller_role_guard.dart
import 'package:firebase_auth/firebase_auth.dart';
//import 'package:flutter/material.dart';
import 'package:shared_services/shared_services.dart';

class MatrixRoleGuard {
  final RtdbService _rtdbService;
  final FirebaseAuth _auth;

  MatrixRoleGuard({RtdbService? rtdbService, FirebaseAuth? auth})
    : _rtdbService = rtdbService ?? RtdbService(),
      _auth = auth ?? FirebaseAuth.instance;

  /// Mengembalikan `true` jika diizinkan masuk ke Seller Sphere,
  /// atau `false` jika ditolak (otomatis signOut).
  Future<bool> verifyMatrixAccess({
    String? messageOnReject,
    void Function(String message)? onRejected,
  }) async {
    final user = _auth.currentUser;
    if (user == null) return false;

    final uid = user.uid;
    final email = (user.email ?? '').trim().toLowerCase();
    // 1. Cek profil anggota di matrix_members/$uid (sesuai rule_rtdb.json)
    final userProfile = await _rtdbService.getMap('users/$uid');
    if (userProfile == null) {
      await _auth.signOut();
      onRejected?.call(
        messageOnReject ?? 'Profil pengguna di users/$uid tidak ditemukan.',
      );
      return false;
    }
    // 2. Cek status aktif akun
    final isActive = userProfile['isActive'] != false;
    if (!isActive) {
      await _auth.signOut();
      onRejected?.call(messageOnReject ?? 'Akun sedang dinonaktifkan.');
      return false;
    }
    // 3. Cek blokir eksplisit atau daftar blokir admin (opsional)
    final isBlockedFlag =
        userProfile['isMatrixBlocked'] == true ||
        userProfile['matrixAccess'] == 'blocked';
    final blockedByUid = await _rtdbService.getMap(
      'matrix_access_control/blocked_uids/$uid',
    );
    final emailKey = email.replaceAll('.', ',');
    final blockedByEmail = emailKey.isNotEmpty
        ? await _rtdbService.getMap(
            'matrix_access_control/blocked_emails/$emailKey',
          )
        : null;

    if (isBlockedFlag || blockedByUid != null || blockedByEmail != null) {
      await _auth.signOut();
      onRejected?.call(
        messageOnReject ??
            'Akses ke Matrix Sphere diblokir. Hubungi admin untuk persetujuan.',
      );
      return false;
    }
    // 4. Periksa persetujuan admin pada users/$uid/roles
    final rolesMap = userProfile['roles'] is Map
        ? Map<String, dynamic>.from(userProfile['roles'] as Map)
        : <String, dynamic>{};

    final isMatrixMember =
        rolesMap['isMatrixMember'] == true ||
        userProfile['matrixApproved'] == true ||
        userProfile['matrixAccess'] == 'approved';

    if (!isMatrixMember) {
      await _auth.signOut();
      onRejected?.call(
        messageOnReject ??
            'Akun ini belum mendapat persetujuan admin untuk masuk ke Matrix Sphere.',
      );
      return false;
    }
    return true;
  }
}
