// lib/navigations/shop_role_guard.dart
import 'package:firebase_auth/firebase_auth.dart';
//import 'package:flutter/material.dart';
import 'package:shared_services/shared_services.dart';

class ShopRoleGuard {
  final RtdbService _rtdbService;
  final FirebaseAuth _auth;

  ShopRoleGuard({RtdbService? rtdbService, FirebaseAuth? auth})
    : _rtdbService = rtdbService ?? RtdbService(),
      _auth = auth ?? FirebaseAuth.instance;

  /// Mengembalikan `true` jika diizinkan masuk ke shop Sphere,
  /// atau `false` jika ditolak (otomatis signOut).
  Future<bool> verifyShopAccess({
    String? messageOnReject,
    void Function(String message)? onRejected,
  }) async {
    final user = _auth.currentUser;
    if (user == null) return false;

    final uid = user.uid;

    // 1. Ambil profil penjual dari `users/$uid`
    final shopProfile = await _rtdbService.getMap('users/$uid');

    if (shopProfile == null) {
      await _auth.signOut();
      onRejected?.call(
        messageOnReject ?? 'Akun ini belum terdaftar sebagai shop.',
      );
      return false;
    }

    // 2. Pastikan UID pada data valid dan sesuai dengan user yang login
    final profileUid = (shopProfile['uid'] ?? uid).toString().trim();
    if (profileUid.isEmpty) {
      await _auth.signOut();
      onRejected?.call(messageOnReject ?? 'UID penjual tidak valid.');
      return false;
    }
    // 3. Pastikan akun shop aktif
    final isActive = shopProfile['isActive'] == true;
    if (!isActive) {
      await _auth.signOut();
      onRejected?.call(messageOnReject ?? 'Akun shop sedang tidak aktif.');
      return false;
    }
    // 4. Pastikan `shopUid` (atau `shopId`) tersedia
    final shopUid =
        (shopProfile['shopUid'] ?? shopProfile['shopId'])
            ?.toString()
            .trim() ??
        '';
    if (shopUid.isEmpty) {
      await _auth.signOut();
      onRejected?.call(messageOnReject ?? 'Shop UID belum terisi pada Shop.');
      return false;
    }

    // 5. Pastikan sudah diverifikasi oleh Matrix Sphere
    final isVerifiedBool = shopProfile['isVerifiedByMatrix'] == true;
    final status =
        shopProfile['verificationStatus']?.toString().trim().toLowerCase() ??
        '';
    final isVerifiedByMatrix = isVerifiedBool || status == 'verified';

    if (!isVerifiedByMatrix) {
      await _auth.signOut();
      onRejected?.call(
        messageOnReject ?? 'Akun shop belum diverifikasi oleh Matrix Sphere.',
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
    final shopShopUid = shopProfile['ShopUid']?.toString().trim() ?? '';
    if (!shopActive || (shopShopUid.isNotEmpty && shopShopUid != uid)) {
      await _auth.signOut();
      onRejected?.call(
        messageOnReject ?? 'Toko tidak aktif atau tidak sesuai dengan Shop.',
      );
      return false;
    }*/

    return true;
  }
}
