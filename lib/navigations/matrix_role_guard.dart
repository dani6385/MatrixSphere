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
    // 1. Cek profil anggota di matrix_members/$uid (sesuai rule_rtdb.json)
    final memberProfile = await _rtdbService.getMap('matrix_members/$uid');
    if (memberProfile == null) {
      await _auth.signOut();
      onRejected?.call(
        messageOnReject ??
            'Akun ini tidak terdaftar sebagai anggota Matrix Sphere.',
      );
      return false;
    }
    // 2. Pastikan role anggota Matrix valid
    final role = memberProfile['role']?.toString().trim() ?? '';
    if (role.isEmpty) {
      await _auth.signOut();
      onRejected?.call(messageOnReject ?? 'Role anggota Matrix belum diatur.');
      return false;
    }
    // 3. Wajib memiliki UID Shop (cek field di profil matrix_members/$uid atau node shop_sphere/$uid)
    final shopUidFromMember =
        (memberProfile['shopUid'] ?? memberProfile['shopId'])
            ?.toString()
            .trim() ??
        '';

    final shopProfile = await _rtdbService.getMap('shop_sphere/$uid');
    final hasValidShopUid = shopUidFromMember.isNotEmpty || shopProfile != null;

    if (!hasValidShopUid) {
      await _auth.signOut();
      onRejected?.call(
        messageOnReject ??
            'Karyawan Matrix wajib memiliki UID Shop yang aktif untuk masuk.',
      );
      return false;
    }

    return true;
  }
}
