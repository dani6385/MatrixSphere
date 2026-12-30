import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_services/firebase/rtdb_service.dart';

/// Ruang lingkup divisi agar hak akses **Matrix** dan **Seller** tidak tercampur.
enum DivisionScope { matrix, seller }

/// Default minimal divisi unik per UID saat validasi non-bypass aktif.
const int defaultMinRequiredDivisionsPerUid = 3;

/// Mem-parse daftar/peta ID divisi (`min..max`) dari RTDB secara aman.
Set<int> parseDivisionIds(
  Object? raw, {
  int min = 1,
  int max = 20,
}) {
  final result = <int>{};
  if (raw is List) {
    for (final item in raw) {
      final parsed = int.tryParse('$item');
      if (parsed != null && parsed >= min && parsed <= max) {
        result.add(parsed);
      }
    }
  } else if (raw is Map) {
    for (final entry in raw.entries) {
      if (entry.value != true) continue;
      final parsed = int.tryParse(entry.key.toString());
      if (parsed != null && parsed >= min && parsed <= max) {
        result.add(parsed);
      }
    }
  }
  return result;
}

/// Mengecek apakah key [shopId] bernilai aktif (`true`) di map RTDB.
bool isDivisionShopEnabled(Object? rawMap, String shopId) {
  if (rawMap is! Map) return false;
  final value = rawMap[shopId];
  return value == true || value?.toString().toLowerCase() == 'true';
}

/// Aturan validasi akses divisi generik lintas scope.
bool checkDivisionRule({
  required Set<int> divisions,
  required int requiredDivision,
  int minRequired = defaultMinRequiredDivisionsPerUid,
  Set<int> bypassDivisions = const <int>{},
}) {
  if (requiredDivision < 1 || requiredDivision > 20) return false;
  if (bypassDivisions.any(divisions.contains)) return true;
  if (divisions.length < minRequired) return false;
  return divisions.contains(requiredDivision);
}

/// Menghitung set divisi aktif Matrix dari snapshot `uid_access/$uid`.
/// Wajib `matrixActive == true`.
Set<int> resolveMatrixDivisionsFromMap(Map<String, dynamic>? access) {
  if (access == null || access['matrixActive'] != true) {
    return const <int>{};
  }
  return parseDivisionIds(access['divisions']);
}

/// Menghitung set divisi aktif Seller Sphere dari snapshot RTDB tanpa query ganda.
Set<int> resolveSellerDivisionsFromMaps({
  required String uid,
  required String? shopId,
  Map<String, dynamic>? uidAccessMap,
  Map<String, dynamic>? sellerMap,
  Map<String, dynamic>? sellerSphereShopMap,
  List<int> allDivisions = const <int>[
    1, 2, 3, 4, 5, 6, 7, 8, 9, 10,
    11, 12, 13, 14, 15, 16, 17, 18, 19, 20,
  ],
  Set<int> defaultWorkerDivisions = const <int>{1, 2, 3, 4, 5, 7, 8, 9, 15},
  int superAdminDivision = 20,
}) {
  final cleanUid = uid.trim();
  final cleanShopId = shopId?.trim() ?? '';
  if (cleanUid.isEmpty) return const <int>{};

  // 1. Owner toko (atau tercantum di ownedShops) selalu memiliki akses penuh.
  final ownerId = (sellerMap?['ownerId'] ?? sellerMap?['ownerUid'] ?? '')
      .toString()
      .trim();
  final sphereOwnerUid = (sellerSphereShopMap?['ownerUid'] ?? '')
      .toString()
      .trim();
  final isOwnedShop =
      cleanShopId.isNotEmpty &&
      isDivisionShopEnabled(uidAccessMap?['ownedShops'], cleanShopId);

  if (ownerId == cleanUid || sphereOwnerUid == cleanUid || isOwnedShop) {
    return allDivisions.toSet();
  }

  // 2. Super Admin Matrix aktif ikut mendapat akses penuh lintas toko.
  if (uidAccessMap?['matrixActive'] == true) {
    final matrixDivisions = parseDivisionIds(uidAccessMap?['divisions']);
    if (matrixDivisions.contains(superAdminDivision)) {
      return allDivisions.toSet();
    }
  }

  final collected = <int>{};

  // 3. Cek `uid_access/$uid/sellerDivisions` (global atau scoped per shopId).
  final rawSellerDivisions = uidAccessMap?['sellerDivisions'];
  if (rawSellerDivisions is Map && cleanShopId.isNotEmpty) {
    final shopScoped = rawSellerDivisions[cleanShopId];
    if (shopScoped != null) {
      collected.addAll(parseDivisionIds(shopScoped));
    } else {
      collected.addAll(parseDivisionIds(rawSellerDivisions));
    }
  } else if (rawSellerDivisions != null) {
    collected.addAll(parseDivisionIds(rawSellerDivisions));
  }

  // 4. Cek divisi spesifik pekerja pada `seller/$shopId/employees/*`.
  final employees = sellerMap?['employees'];
  if (employees is Map) {
    for (final entry in employees.entries) {
      if (entry.value is! Map) continue;
      final emp = Map<String, dynamic>.from(entry.value as Map);
      final empUid = (emp['uid'] ?? entry.key).toString().trim();
      if (empUid != cleanUid) continue;
      if (emp['active'] == false) return const <int>{};
      final empDivs = parseDivisionIds(emp['divisions']);
      if (empDivs.isNotEmpty) {
        collected.addAll(empDivs);
      }
      final role = (emp['role'] ?? '').toString().trim().toLowerCase();
      if (role == 'owner' || role == 'admin' || role == 'manager') {
        return allDivisions.toSet();
      }
    }
  }

  if (collected.isNotEmpty) {
    return collected;
  }

  // 5. Fallback kompatibilitas: anggota aktif `sellerShops/$shopId`.
  final isSellerMember =
      cleanShopId.isNotEmpty &&
      isDivisionShopEnabled(uidAccessMap?['sellerShops'], cleanShopId);
  if (isSellerMember) {
    return defaultWorkerDivisions;
  }

  return const <int>{};
}

/// Service satu pintu untuk membaca & memvalidasi divisi berdasarkan [DivisionScope].
class DivisionAccessService {
  DivisionAccessService._();

  static const Set<int> sellerBypassDivisions = <int>{18, 19, 20};

  static Future<Set<int>> getDivisions({
    required DivisionScope scope,
    String? uid,
    String? shopId,
    RtdbService? db,
  }) async {
    final targetUid =
        (uid ?? FirebaseAuth.instance.currentUser?.uid ?? '').trim();
    if (targetUid.isEmpty) return const <int>{};

    final database = db ?? rtdbService;
    final uidAccess = await database.getMap('uid_access/$targetUid');

    if (scope == DivisionScope.matrix) {
      return resolveMatrixDivisionsFromMap(uidAccess);
    }

    String cleanShopId = shopId?.trim() ?? '';
    if (cleanShopId.isEmpty) {
      cleanShopId = (uidAccess?['primaryShopId'] ?? '').toString().trim();
    }

    Map<String, dynamic>? sellerMap;
    Map<String, dynamic>? sellerSphereShopMap;
    if (cleanShopId.isNotEmpty) {
      final results = await Future.wait<Map<String, dynamic>?>([
        database.getMap('seller/$cleanShopId').catchError((_) => null),
        database
            .getMap('seller_sphere/shops/$cleanShopId')
            .catchError((_) => null),
      ]);
      sellerMap = results[0];
      sellerSphereShopMap = results[1];
    }

    return resolveSellerDivisionsFromMaps(
      uid: targetUid,
      shopId: cleanShopId.isEmpty ? null : cleanShopId,
      uidAccessMap: uidAccess,
      sellerMap: sellerMap,
      sellerSphereShopMap: sellerSphereShopMap,
    );
  }

  static Future<bool> hasAccess({
    required DivisionScope scope,
    required int requiredDivision,
    String? uid,
    String? shopId,
    int minRequired = defaultMinRequiredDivisionsPerUid,
    RtdbService? db,
  }) async {
    final divisions = await getDivisions(
      scope: scope,
      uid: uid,
      shopId: shopId,
      db: db,
    );
    return checkDivisionRule(
      divisions: divisions,
      requiredDivision: requiredDivision,
      minRequired: minRequired,
      bypassDivisions: scope == DivisionScope.seller
          ? sellerBypassDivisions
          : const <int>{},
    );
  }
}
