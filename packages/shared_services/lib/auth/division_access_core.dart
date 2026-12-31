import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_services/firebase/rtdb_service.dart';

/// Ruang lingkup divisi agar hak akses **Matrix** dan **Seller** tidak tercampur.
enum DivisionScope { matrix, seller }

/// Default minimal divisi unik per UID saat validasi non-bypass aktif.
const int defaultMinRequiredDivisionsPerUid = 3;

const int basicDivisionId = 1;
const int auditorDivisionId = 17;
const int managerDivisionId = 18;
const int ownerDivisionId = 19;
const int superAdminDivisionId = 20;

/// Masa jabatan Super Admin hasil voting Owner: 1 tahun (365 hari).
const Duration superAdminTermDuration = Duration(days: 365);

/// Super Admin (20) HANYA berwenang menunjuk/mencabut akses Owner (19),
/// Manager (18), dan Auditor (17) — tidak mendapat akses penuh ke divisi lain.
const Set<int> superAdminAssignableDivisions = <int>{
  auditorDivisionId,
  managerDivisionId,
  ownerDivisionId,
};

/// Cakupan divisi Manager Matrix: hanya mengelola pekerja & keuangan (+ Divisi 1).
const Set<int> matrixManagerAllowedDivisions = <int>{
  basicDivisionId,
  10, // financeVerify
  11, // financeManage
  12, // hrAction
  13, // userManagement
  managerDivisionId,
};

/// Cakupan divisi Manager Seller: hanya mengelola pekerja & keuangan (+ Divisi 1).
const Set<int> sellerManagerAllowedDivisions = <int>{
  basicDivisionId,
  2, // attendance
  10, // financeView
  11, // financeManage
  13, // staffManage
  managerDivisionId,
};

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

/// Setiap pengguna yang memiliki salah satu divisi 2–20 wajib otomatis
/// disertai **Divisi 1** (lihat umum & balas chat).
Set<int> normalizeDivisionsWithBasic(Iterable<int> divisions) {
  final normalized = <int>{};
  bool hasHigherDivision = false;
  for (final id in divisions) {
    if (id < 1 || id > 20) continue;
    normalized.add(id);
    if (id >= 2 && id <= 20) {
      hasHigherDivision = true;
    }
  }
  if (hasHigherDivision) {
    normalized.add(basicDivisionId);
  }
  return normalized;
}

/// Mengecek apakah masa jabatan Super Admin (1 tahun hasil voting Owner) aktif.
bool isSuperAdminTermActive(
  Map<String, dynamic>? termMap, {
  String? expectedUid,
  DateTime? now,
}) {
  if (termMap == null || termMap.isEmpty) return false;
  final currentUid = (termMap['uid'] ?? termMap['electedUid'] ?? '')
      .toString()
      .trim();
  if (currentUid.isEmpty) return false;
  if (expectedUid != null &&
      expectedUid.trim().isNotEmpty &&
      currentUid != expectedUid.trim()) {
    return false;
  }
  if (termMap['active'] == false) return false;

  int? parseMs(Object? raw) {
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    if (raw is String) {
      return int.tryParse(raw.trim()) ??
          DateTime.tryParse(raw.trim())?.millisecondsSinceEpoch;
    }
    return null;
  }

  final nowMs = (now ?? DateTime.now()).millisecondsSinceEpoch;
  final startMs = parseMs(termMap['termStartsAt'] ?? termMap['startedAt']);
  final expiryMs = parseMs(termMap['termExpiresAt'] ?? termMap['expiresAt']);
  if (expiryMs == null) return false;
  if (startMs != null && nowMs < startMs) return false;
  return nowMs < expiryMs;
}

/// Membuat payload periode jabatan Super Admin selama 1 tahun penuh (365 hari).
Map<String, Object?> buildSuperAdminTermRecord({
  required String electedUid,
  required String termId,
  required int totalVotes,
  DateTime? startedAt,
}) {
  final start = (startedAt ?? DateTime.now()).toUtc();
  final expiry = start.add(superAdminTermDuration);
  return <String, Object?>{
    'termId': termId.trim(),
    'uid': electedUid.trim(),
    'active': true,
    'totalVotes': totalVotes,
    'termStartsAt': start.millisecondsSinceEpoch,
    'termExpiresAt': expiry.millisecondsSinceEpoch,
    'termDurationDays': superAdminTermDuration.inDays,
  };
}

/// Menghitung pemenang voting Super Admin dari peta `governance/super_admin_votes/$termId`.
({String? winnerUid, int voteCount, Map<String, int> tallies})
tallySuperAdminVotes(Map<String, dynamic>? votesMap) {
  final tallies = <String, int>{};
  if (votesMap == null || votesMap.isEmpty) {
    return (winnerUid: null, voteCount: 0, tallies: tallies);
  }

  for (final entry in votesMap.entries) {
    final vote = entry.value;
    if (vote is! Map) continue;
    final candidateUid = (vote['candidateUid'] ?? '').toString().trim();
    if (candidateUid.isEmpty) continue;
    tallies[candidateUid] = (tallies[candidateUid] ?? 0) + 1;
  }

  String? winnerUid;
  int maxVotes = 0;
  for (final entry in tallies.entries) {
    if (entry.value > maxVotes) {
      maxVotes = entry.value;
      winnerUid = entry.key;
    }
  }
  return (winnerUid: winnerUid, voteCount: maxVotes, tallies: tallies);
}

/// Mengecek apakah aktor dengan [actorDivisions] boleh memberikan/mencabut
/// [targetDivision] sesuai prinsip pembatasan wewenang:
/// - Super Admin (20): hanya boleh mengatur Owner (19), Manager (18), Auditor (17).
/// - Manager (18): hanya boleh mengatur pekerja & keuangan (bukan 17/19/20).
bool canActorAssignDivision({
  required Set<int> actorDivisions,
  required int targetDivision,
  required DivisionScope scope,
}) {
  if (targetDivision < 1 || targetDivision > 20) return false;
  if (targetDivision == basicDivisionId) return true;

  final isSuperAdmin = actorDivisions.contains(superAdminDivisionId);
  if (isSuperAdmin && superAdminAssignableDivisions.contains(targetDivision)) {
    return true;
  }

  final isManager = actorDivisions.contains(managerDivisionId);
  if (isManager) {
    final managerAllowed = scope == DivisionScope.seller
        ? sellerManagerAllowedDivisions
        : matrixManagerAllowedDivisions;
    if (targetDivision != managerDivisionId &&
        targetDivision != ownerDivisionId &&
        targetDivision != auditorDivisionId &&
        targetDivision != superAdminDivisionId &&
        managerAllowed.contains(targetDivision)) {
      return true;
    }
  }

  return false;
}

/// Mengecek apakah key [shopId] bernilai aktif (`true`) di map RTDB.
bool isDivisionShopEnabled(Object? rawMap, String shopId) {
  if (rawMap is! Map) return false;
  final value = rawMap[shopId];
  return value == true || value?.toString().toLowerCase() == 'true';
}

/// Aturan validasi akses divisi generik lintas scope.
/// TIDAK ADA bypass penuh untuk Owner (19), Manager (18), maupun Super Admin (20).
bool checkDivisionRule({
  required Set<int> divisions,
  required int requiredDivision,
  int minRequired = defaultMinRequiredDivisionsPerUid,
  Set<int> bypassDivisions = const <int>{},
}) {
  if (requiredDivision < 1 || requiredDivision > 20) return false;
  final normalized = normalizeDivisionsWithBasic(divisions);
  if (requiredDivision == basicDivisionId && normalized.isNotEmpty) {
    return true;
  }
  if (bypassDivisions.any(normalized.contains)) return true;
  if (normalized.contains(requiredDivision)) {
    if (requiredDivision == superAdminDivisionId ||
        requiredDivision == ownerDivisionId ||
        requiredDivision == managerDivisionId ||
        requiredDivision == auditorDivisionId) {
      return true;
    }
    return normalized.length >= minRequired;
  }
  return false;
}

/// Menghitung set divisi aktif Matrix dari snapshot `uid_access/$uid`.
/// Wajib `matrixActive == true`. Bila terdapat divisi `20`, masa jabatan
/// 1 tahun pada [superAdminTermMap] diverifikasi jika disediakan.
Set<int> resolveMatrixDivisionsFromMap(
  Map<String, dynamic>? access, {
  Map<String, dynamic>? superAdminTermMap,
  String? uid,
  DateTime? now,
}) {
  if (access == null || access['matrixActive'] != true) {
    return const <int>{};
  }
  final parsed = normalizeDivisionsWithBasic(
    parseDivisionIds(access['divisions']),
  );

  // Bila term voting sudah tercatat dan tidak valid/kedaluwarsa, cabut divisi 20.
  if (parsed.contains(superAdminDivisionId) && superAdminTermMap != null) {
    final activeTerm = isSuperAdminTermActive(
      superAdminTermMap,
      expectedUid: uid,
      now: now,
    );
    if (!activeTerm) {
      parsed.remove(superAdminDivisionId);
    }
  }

  return parsed;
}

/// Menghitung set divisi aktif Seller Sphere dari snapshot RTDB secara terbatas
/// (TANPA bypass akses penuh 1–20 bagi Owner, Manager, maupun Super Admin).
Set<int> resolveSellerDivisionsFromMaps({
  required String uid,
  required String? shopId,
  Map<String, dynamic>? uidAccessMap,
  Map<String, dynamic>? sellerMap,
  Map<String, dynamic>? sellerSphereShopMap,
  Set<int> defaultWorkerDivisions = const <int>{1, 2, 3, 4, 5, 7, 8, 9, 15},
  int superAdminDivision = superAdminDivisionId,
}) {
  final cleanUid = uid.trim();
  final cleanShopId = shopId?.trim() ?? '';
  if (cleanUid.isEmpty) return const <int>{};

  final collected = <int>{};

  // 1. Cek `uid_access/$uid/sellerDivisions` (global atau scoped per shopId).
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

  // 2. Cek divisi spesifik pekerja pada `shopId/$shopId/employees/*`.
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
      if (role == 'manager') {
        // Manager hanya boleh mengelola pekerja & keuangan (+ Divisi 1).
        collected.addAll(sellerManagerAllowedDivisions);
      } else if (role == 'owner') {
        collected.addAll(const <int>{basicDivisionId, ownerDivisionId});
      } else if (role == 'auditor') {
        collected.addAll(const <int>{basicDivisionId, auditorDivisionId});
      }
    }
  }

  // 3. Pemilik toko (`ownerId` / `ownerUid` / `ownedShops`): hanya divisi Owner +
  //    Divisi 1 (ditambah divisi eksplisit yang sudah tercatat di `collected`).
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
    collected.addAll(const <int>{basicDivisionId, ownerDivisionId});
  }

  // 4. Super Admin Matrix (20) TIDAK lagi diberi akses penuh ke semua toko;
  //    hanya membawa divisi 1 & 20 bila aktif (untuk menunjuk 17/18/19).
  if (uidAccessMap?['matrixActive'] == true) {
    final matrixDivisions = parseDivisionIds(uidAccessMap?['divisions']);
    if (matrixDivisions.contains(superAdminDivision)) {
      collected.addAll(<int>{basicDivisionId, superAdminDivision});
    }
  }

  if (collected.isNotEmpty) {
    return normalizeDivisionsWithBasic(collected);
  }

  // 5. Fallback kompatibilitas: anggota aktif `sellerShops/$shopId`.
  final isSellerMember =
      cleanShopId.isNotEmpty &&
      isDivisionShopEnabled(uidAccessMap?['sellerShops'], cleanShopId);
  if (isSellerMember) {
    return normalizeDivisionsWithBasic(defaultWorkerDivisions);
  }

  return const <int>{};
}

/// Service satu pintu untuk membaca & memvalidasi divisi serta voting Super Admin.
class DivisionAccessService {
  DivisionAccessService._();

  /// Tidak ada divisi yang otomatis bypass seluruh akses.
  static const Set<int> sellerBypassDivisions = <int>{};

  static const String superAdminTermPath = 'governance/super_admin_term';
  static String superAdminVotesPath(String termId) =>
      'governance/super_admin_votes/${termId.trim()}';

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
      Map<String, dynamic>? termMap;
      try {
        termMap = await database.getMap(superAdminTermPath);
      } catch (_) {}
      return resolveMatrixDivisionsFromMap(
        uidAccess,
        superAdminTermMap: termMap,
        uid: targetUid,
      );
    }

    String cleanShopId = shopId?.trim() ?? '';
    if (cleanShopId.isEmpty) {
      cleanShopId = (uidAccess?['primaryShopId'] ?? '').toString().trim();
    }

    Map<String, dynamic>? shopMap;
    if (cleanShopId.isNotEmpty) {
      shopMap = await database
          .getMap('shopId/$cleanShopId')
          .catchError((_) => null);
    }

    return resolveSellerDivisionsFromMaps(
      uid: targetUid,
      shopId: cleanShopId.isEmpty ? null : cleanShopId,
      uidAccessMap: uidAccess,
      sellerMap: shopMap,
      sellerSphereShopMap: shopMap,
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
      bypassDivisions: const <int>{},
    );
  }

  /// Owner (19) memberikan 1 suara untuk kandidat Super Admin (20) per periode [termId].
  static Future<void> castSuperAdminVote({
    required String termId,
    required String candidateUid,
    String? voterUid,
    RtdbService? db,
  }) async {
    final cleanTermId = termId.trim();
    final cleanCandidate = candidateUid.trim();
    final resolvedVoter =
        (voterUid ?? FirebaseAuth.instance.currentUser?.uid ?? '').trim();
    if (cleanTermId.isEmpty || cleanCandidate.isEmpty || resolvedVoter.isEmpty) {
      throw ArgumentError('termId, candidateUid, dan voterUid wajib diisi.');
    }

    final database = db ?? rtdbService;
    final voterDivisions = await getDivisions(
      scope: DivisionScope.matrix,
      uid: resolvedVoter,
      db: database,
    );
    if (!voterDivisions.contains(ownerDivisionId)) {
      throw StateError(
        'Hanya Owner (Divisi 19) yang dapat melakukan voting Super Admin.',
      );
    }

    await database.setData(
      '${superAdminVotesPath(cleanTermId)}/$resolvedVoter',
      <String, Object?>{
        'termId': cleanTermId,
        'voterUid': resolvedVoter,
        'candidateUid': cleanCandidate,
        'votedAt': DateTime.now().millisecondsSinceEpoch,
      },
    );
  }
}
