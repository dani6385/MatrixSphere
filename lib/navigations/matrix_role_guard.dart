// lib/navigations/seller_role_guard.dart
import 'package:firebase_auth/firebase_auth.dart';
//import 'package:flutter/material.dart';
import 'package:shared_services/shared_services.dart';

class MatrixRoleGuard {
  final RtdbService _rtdbService;
  final FirebaseAuth _auth;

  MatrixRoleGuard({
    RtdbService? rtdbService,
    FirebaseAuth? auth,
  })  : _rtdbService = rtdbService ?? RtdbService(),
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

    // 1. Cek apakah UID berada di node member/shop/$uid
    final shopMemberMap = await _rtdbService.getMap('member/shop/$uid');
    if (shopMemberMap != null) {
      await _auth.signOut();
      onRejected?.call(
        messageOnReject ??
            'Akun ini terdaftar sebagai Shop dan tidak memiliki akses ke Seller Sphere.',
      );
      return false;
    }

    // 2. Opsional: pastikan UID memang terdaftar sebagai seller di seller_sphere/$uid
    final sellerProfile = await _rtdbService.getMap('seller_sphere/$uid');
    if (sellerProfile == null) {
      await _auth.signOut();
      onRejected?.call(
        'Akun ini belum terdaftar sebagai Seller.',
      );
      return false;
    }

    return true;
  }
}