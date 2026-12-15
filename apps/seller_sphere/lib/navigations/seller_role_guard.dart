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
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      return const RoleGuardDecisionResult(
        isAllowed: false,
        rejectMessage: 'Sesi login tidak ditemukan. Silakan masuk terlebih dahulu.',
      );
    }

    final uid = user.uid;
    final accessMap = await _db.getMap('uid_access/$uid');

    // 1. Cek apakah user adalah pemilik toko (ownerId) terverifikasi
    final ownedShopsRaw = accessMap?['ownedShops'];
    if (ownedShopsRaw is Map && ownedShopsRaw.isNotEmpty) {
      for (final entry in ownedShopsRaw.entries) {
        final shopId = entry.key.toString().trim();
        if (shopId.isEmpty) continue;

        final shopNode = await _db.getMap('seller/$shopId');
        final ownerId = shopNode?['ownerId']?.toString().trim();
        final verified = shopNode?['verified'] == true;
        final active = shopNode?['active'] != false;

        if (shopNode != null && ownerId == uid && verified && active) {
          return RoleGuardDecisionResult(
            isAllowed: true,
            role: 'shop_owner',
            shopId: shopId,
            isMatrixVerified: verified,
          );
        }
      }
    }

    // 2. Cek apakah user terdaftar sebagai pekerja toko aktif (sellerEmployeeId)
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
        final shopActive = shopNode?['active'] != false;
        final empNode = await _db.getMap(
          'seller/$shopId/employees/$sellerEmpId',
        );

        final empActive = empNode?['active'] == true;
        final empUid = empNode?['uid']?.toString().trim();

        if (shopActive && empNode != null && empActive && empUid == uid) {
          final empRole =
              empNode['role']?.toString().trim().isNotEmpty == true
              ? empNode['role'].toString().trim()
              : 'seller_staff';

          return RoleGuardDecisionResult(
            isAllowed: true,
            role: empRole,
            shopId: shopId,
            employeeId: sellerEmpId,
            isSellerWorker: true,
            isMatrixVerified: shopNode?['verified'] == true,
          );
        }
      }
    }

    if (signOutOnReject) {
      await _auth.signOut();
    }

    return const RoleGuardDecisionResult(
      isAllowed: false,
      isSellerWorker: false,
      rejectMessage:
          'Akun Anda tidak terdaftar sebagai pemilik toko terverifikasi maupun pekerja seller aktif.',
    );
  }
}