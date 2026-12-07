// lib/navigations/seller_role_guard.dart
import 'package:firebase_auth/firebase_auth.dart';
//import 'package:flutter/material.dart';
import 'package:shared_services/shared_services.dart';

class SellerRoleGuard {
  final RtdbService _rtdbService;
  final FirebaseAuth _auth;

  SellerRoleGuard({RtdbService? rtdbService, FirebaseAuth? auth})
    : _rtdbService = rtdbService ?? RtdbService(),
      _auth = auth ?? FirebaseAuth.instance;

  /// Mengembalikan `true` jika diizinkan masuk ke Seller Sphere,
  /// atau `false` jika ditolak (otomatis signOut).
  Future<bool> verifySellerAccess({
    String? messageOnReject,
    void Function(String message)? onRejected,
  }) async {
    final user = _auth.currentUser;
    if (user == null) return false;

    final uid = user.uid;

    // 1. Ambil profil penjual dari `users/$uid`
    final sellerProfile = await _rtdbService.getMap('users/$uid');

    if (sellerProfile == null) {
      await _auth.signOut();
      onRejected?.call(
        messageOnReject ?? 'Akun ini belum terdaftar sebagai Seller.',
      );
      return false;
    }

    // 2. Pastikan UID pada data valid dan sesuai dengan user yang login
    final profileUid = (sellerProfile['uid'] ?? uid).toString().trim();
    if (profileUid.isEmpty) {
      await _auth.signOut();
      onRejected?.call(messageOnReject ?? 'UID penjual tidak valid.');
      return false;
    }
    // 3. Pastikan akun seller aktif
    final isActive = sellerProfile['isActive'] == true;
    if (!isActive) {
      await _auth.signOut();
      onRejected?.call(messageOnReject ?? 'Akun Seller sedang tidak aktif.');
      return false;
    }
    // 4. Pastikan `shopUid` (atau `shopId`) tersedia
    final shopUid =
        (sellerProfile['shopUid'] ?? sellerProfile['shopId'])
            ?.toString()
            .trim() ??
        '';
    if (shopUid.isEmpty) {
      await _auth.signOut();
      onRejected?.call(messageOnReject ?? 'Shop UID belum terisi pada Seller.');
      return false;
    }

    // 5. Pastikan sudah diverifikasi oleh Matrix Sphere
    final isVerifiedBool = sellerProfile['isVerifiedByMatrix'] == true;
    final status =
        sellerProfile['verificationStatus']?.toString().trim().toLowerCase() ??
        '';
    final isVerifiedByMatrix = isVerifiedBool || status == 'verified';

    if (!isVerifiedByMatrix) {
      await _auth.signOut();
      onRejected?.call(
        messageOnReject ?? 'Akun Seller belum diverifikasi oleh Matrix Sphere.',
      );
      return false;
    }
    /*/ 6. Pastikan data toko di `members/shop_sphere/$shopUid` ada dan aktif
    final shopProfile =
        await _rtdbService.getMap('shops/$shopUid') ??
        await _rtdbService.getMap('members/shop_sphere/$shopUid');
    if (shopProfile == null) {
      await _auth.signOut();
      onRejected?.call(
        messageOnReject ?? 'Data toko tidak ditemukan pada sistem.',
      );
      return false;
    }

    final shopActive = shopProfile['isActive'] == true;
    final shopSellerUid = shopProfile['sellerUid']?.toString().trim() ?? '';
    if (!shopActive || (shopSellerUid.isNotEmpty && shopSellerUid != uid)) {
      await _auth.signOut();
      onRejected?.call(
        messageOnReject ?? 'Toko tidak aktif atau tidak sesuai dengan Seller.',
      );
      return false;
    }*/

    return true;
  }
}
