import 'package:firebase_auth/firebase_auth.dart';
import 'package:matrix_sphere/navigations/matrix_role_guard.dart';
import 'package:shared_services/shared_services.dart';

class SellerRoleGuard {
  SellerRoleGuard({RtdbService? db, FirebaseAuth? auth})
    : _db = db ?? rtdbService,
      _auth = auth ?? FirebaseAuth.instance;

  final RtdbService _db;
  final FirebaseAuth _auth;

  Future<RoleGuardDecisionResult> evaluateSellerAccess({
    bool signOutOnReject = false,
    String? requiredDivision,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      return const RoleGuardDecisionResult(
        isAllowed: false,
        rejectMessage:
            'Sesi login tidak ditemukan. Silakan masuk terlebih dahulu.',
      );
    }

    final uid = user.uid.trim();
    if (uid.isEmpty) {
      if (signOutOnReject) await _auth.signOut();
      return const RoleGuardDecisionResult(
        isAllowed: false,
        rejectMessage: 'UID pengguna tidak valid.',
      );
    }

    // 0. Cek blokir UID
    final blocked = await _db.getValue<bool>(
      'matrix_access_control/blocked_uids/$uid',
    );
    final userProfile = await _db.getMap('users/$uid');
    if (blocked == true || userProfile?['isMatrixBlocked'] == true) {
      if (signOutOnReject) await _auth.signOut();
      return const RoleGuardDecisionResult(
        isAllowed: false,
        rejectMessage: 'Akun Anda diblokir untuk mengakses Seller Sphere.',
      );
    }

    final accessMap = await _db.getMap('uid_access/$uid');

    // 1. Pemilik toko terverifikasi & aktif (wajib punya shopId non-kosong)
    final ownedShopsRaw = accessMap?['ownedShops'];
    if (ownedShopsRaw is Map && ownedShopsRaw.isNotEmpty) {
      for (final entry in ownedShopsRaw.entries) {
        final shopId = entry.key.toString().trim();
        if (shopId.isEmpty) continue;

        final shopNode = await _db.getMap('seller/$shopId');
        if (shopNode == null) continue;

        final ownerId = shopNode['ownerId']?.toString().trim() ?? '';
        final verified = shopNode['verified'] == true;
        final active = shopNode['active'] != false;

        if (ownerId == uid && verified && active) {
          return RoleGuardDecisionResult(
            isAllowed: true,
            role: 'shop_owner',
            shopId: shopId,
            isMatrixVerified: verified,
          );
        }
      }
    }

    // 2. Pekerja toko aktif (wajib punya shopId & sellerEmployeeId non-kosong)
    final sellerShopsRaw = accessMap?['sellerShops'];
    if (sellerShopsRaw is Map && sellerShopsRaw.isNotEmpty) {
      for (final entry in sellerShopsRaw.entries) {
        final shopId = entry.key.toString().trim();
        final shopAccess = entry.value is Map
            ? Map<String, dynamic>.from(entry.value as Map)
            : <String, dynamic>{};

        final sellerEmpId =
            shopAccess['sellerEmployeeId']?.toString().trim() ?? '';
        if (shopId.isEmpty || sellerEmpId.isEmpty) continue;

        final shopNode = await _db.getMap('seller/$shopId');
        if (shopNode == null) continue;

        final shopActive = shopNode['active'] != false;
        final shopVerified = shopNode['verified'] == true;
        final empNode = await _db.getMap(
          'seller/$shopId/employees/$sellerEmpId',
        );
        if (empNode == null) continue;

        final empActive = empNode['active'] == true;
        final empUid = empNode['uid']?.toString().trim() ?? '';
        final empDivision =
            (empNode['divisions'] ?? shopAccess['divisions'] ?? '')
                .toString()
                .trim();

        if (shopActive && shopVerified && empActive && empUid == uid) {
          if (requiredDivision != null &&
              requiredDivision.trim().isNotEmpty &&
              empDivision != requiredDivision.trim()) {
            continue;
          }

          if (empDivision.isNotEmpty) {
            final divNode = await _db.getMap(
              'seller/$shopId/divisions/$empDivision',
            );
            if (divNode != null && divNode['active'] == false) {
              continue;
            }
          }

          final empRole = empNode['role']?.toString().trim().isNotEmpty == true
              ? empNode['role'].toString().trim()
              : 'seller_staff';

          return RoleGuardDecisionResult(
            isAllowed: true,
            role: empRole,
            shopId: shopId,
            employeeId: sellerEmpId,
            isSellerWorker: true,
            isMatrixVerified: shopVerified,
          );
        }
      }
    }

    // 3. Tolak tegas jika tidak punya shopId maupun employeeId valid
    final shopNode = await _db.getMap('shop_sphere/$uid');
    final isShopAccount =
        shopNode != null ||
        userProfile?['hasShopAccount'] == true ||
        userProfile?['isShopMember'] == true ||
        (userProfile?['role']?.toString().trim().toLowerCase() == 'pembeli');

    if (signOutOnReject) {
      await _auth.signOut();
    }

    return RoleGuardDecisionResult(
      isAllowed: false,
      isSellerWorker: false,
      rejectMessage: isShopAccount
          ? 'Akun Anda belum memiliki shopId atau employeeId aktif. Silakan lengkapi pendaftaran toko (foto & titik lokasi).'
          : 'Akun Anda tidak terdaftar sebagai pemilik toko terverifikasi maupun pekerja seller aktif.',
    );
  }
}
