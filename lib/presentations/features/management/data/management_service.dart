import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_services/shared_services.dart';

import 'management_data.dart';

/// Hasil pemuatan daftar pekerja (Matrix Sphere atau Seller Sphere `shopId`).
class ManagementDirectoryResult {
  final List<WorkerDirectoryItem> workers;
  final bool canRecruit;

  const ManagementDirectoryResult({
    required this.workers,
    required this.canRecruit,
  });
}

/// Service RTDB untuk memuat daftar & merekrut pekerja pada modul Management.
class ManagementService {
  const ManagementService._();

  static String? _pickNonEmpty(List<Object?> candidates) {
    for (final item in candidates) {
      final value = item?.toString().trim() ?? '';
      if (value.isNotEmpty) return value;
    }
    return null;
  }

  static Future<ManagementDirectoryResult> loadDirectory({
    required bool allowMatrixScope,
    String? initialShopId,
  }) async {
    final isSellerPortal = !allowMatrixScope;
    final currentUid = FirebaseAuth.instance.currentUser?.uid.trim() ?? '';
    final byKey = <String, WorkerDirectoryItem>{};
    bool canRecruit = false;

    final userCache = <String, Map<String, dynamic>?>{};
    final accessCache = <String, Map<String, dynamic>?>{};

    Future<Map<String, dynamic>?> getUserSafe(String uid) async {
      if (uid.isEmpty) return null;
      if (userCache.containsKey(uid)) return userCache[uid];
      final data = await rtdbService
          .getMap('users/$uid')
          .catchError((_) => null);
      userCache[uid] = data;
      return data;
    }

    Future<Map<String, dynamic>?> getAccessSafe(String uid) async {
      if (uid.isEmpty) return null;
      if (accessCache.containsKey(uid)) return accessCache[uid];
      final data = await rtdbService
          .getMap('uid_access/$uid')
          .catchError((_) => null);
      accessCache[uid] = data;
      return data;
    }

    Map<String, dynamic>? actorAccess;
    if (currentUid.isNotEmpty) {
      actorAccess = await getAccessSafe(currentUid);
    }

    if (!isSellerPortal) {
      // Matrix Sphere: baca `matrix/employees` + `users/$uid` + `uid_access/$uid`.
      final actorDivs = parseDivisionIds(actorAccess?['divisions']);
      canRecruit =
          actorAccess?['matrixActive'] == true && actorDivs.contains(19);

      final matrixEmployees = await rtdbService.getMap('matrix/employees');
      if (matrixEmployees != null) {
        for (final entry in matrixEmployees.entries) {
          final raw = entry.value;
          if (raw is! Map) continue;
          final map = Map<String, dynamic>.from(raw);
          final empId = entry.key.toString().trim();
          final uid = _pickNonEmpty([map['uid'], empId]) ?? '';
          if (uid.isEmpty) continue;

          final userMap = await getUserSafe(uid);
          final accessMap = await getAccessSafe(uid);
          final divisions = normalizeDivisionsWithBasic(
            parseDivisionIds(accessMap?['divisions']),
          );

          byKey['matrix:$uid'] = WorkerDirectoryItem(
            uid: uid,
            employeeId: empId,
            name:
                _pickNonEmpty([
                  userMap?['displayName'],
                  userMap?['name'],
                  map['name'],
                  map['displayName'],
                  accessMap?['displayName'],
                ]) ??
                '',
            email:
                _pickNonEmpty([
                  userMap?['email'],
                  map['email'],
                  accessMap?['email'],
                ]) ??
                '',
            photoUrl: _pickNonEmpty([
              userMap?['photoUrl'],
              userMap?['photo_url'],
              userMap?['avatarUrl'],
              map['photoUrl'],
              map['photo_url'],
            ]),
            bannerUrl: _pickNonEmpty([
              userMap?['bannerUrl'],
              userMap?['banner_url'],
              userMap?['coverUrl'],
              map['bannerUrl'],
              map['banner_url'],
            ]),
            roleLabel: divisionRoleLabel(divisions),
            shopOrDivision:
                _pickNonEmpty([map['division'], map['department']]) ?? 'Matrix',
            active: map['active'] == true || accessMap?['matrixActive'] == true,
            isOwner: divisions.contains(19),
            divisions: divisions,
          );
        }
      }
    } else {
      // Seller Sphere: baca `shopId/$shopId` milik aktor + `users/$uid`.
      final shopIds = <String>{};
      final cleanedInitial = (initialShopId ?? '').trim();
      if (cleanedInitial.isNotEmpty) shopIds.add(cleanedInitial);

      final primaryShop = (actorAccess?['primaryShopId'] ?? '')
          .toString()
          .trim();
      if (primaryShop.isNotEmpty) shopIds.add(primaryShop);

      for (final key in const ['ownedShops', 'sellerShops']) {
        final rawMap = actorAccess?[key];
        if (rawMap is Map) {
          for (final entry in rawMap.entries) {
            final id = entry.key.toString().trim();
            if (id.isNotEmpty && entry.value == true) shopIds.add(id);
          }
        }
      }

      Set<int> readSellerDivs(Map<String, dynamic>? access, String sId) {
        final raw = access?['sellerDivisions'];
        if (raw is Map && raw[sId] != null) {
          return normalizeDivisionsWithBasic(parseDivisionIds(raw[sId]));
        }
        return const <int>{1};
      }

      for (final shopId in shopIds) {
        final shopMap = await rtdbService
            .getMap('shopId/$shopId')
            .catchError((_) => null);
        if (shopMap == null || shopMap.isEmpty) continue;

        final ownerUid =
            _pickNonEmpty([shopMap['ownerUid'], shopMap['ownerId']]) ?? '';
        final shopActive = shopMap['active'] != false;
        if (ownerUid.isNotEmpty && ownerUid == currentUid) {
          canRecruit = true;
        }

        final seenInShop = <String>{};

        // Pemilik shopId ditampilkan sebagai pekerja agar divisinya dapat diatur.
        if (ownerUid.isNotEmpty) {
          final userMap = await getUserSafe(ownerUid);
          final accessMap = await getAccessSafe(ownerUid);
          final divs = Set<int>.from(readSellerDivs(accessMap, shopId))
            ..add(19);

          byKey['seller:$shopId:$ownerUid'] = WorkerDirectoryItem(
            uid: ownerUid,
            employeeId: 'OWNER_$shopId',
            name:
                _pickNonEmpty([
                  userMap?['displayName'],
                  userMap?['name'],
                  shopMap['ownerName'],
                  shopMap['name'],
                ]) ??
                'Owner',
            email: _pickNonEmpty([userMap?['email'], shopMap['email']]) ?? '',
            photoUrl: _pickNonEmpty([
              userMap?['photoUrl'],
              userMap?['photo_url'],
              userMap?['avatarUrl'],
            ]),
            bannerUrl: _pickNonEmpty([
              userMap?['bannerUrl'],
              userMap?['banner_url'],
              userMap?['coverUrl'],
            ]),
            roleLabel: 'Owner',
            shopOrDivision: shopId,
            active: shopActive,
            isOwner: true,
            divisions: normalizeDivisionsWithBasic(divs),
          );
          seenInShop.add(ownerUid);
        }

        final employees = shopMap['employees'];
        if (employees is Map) {
          for (final entry in employees.entries) {
            final raw = entry.value;
            if (raw is! Map) continue;
            final map = Map<String, dynamic>.from(raw);
            final empId = entry.key.toString().trim();
            final uid = _pickNonEmpty([map['uid'], empId]) ?? '';
            if (uid.isEmpty || seenInShop.contains(uid)) continue;

            final userMap = await getUserSafe(uid);
            final accessMap = await getAccessSafe(uid);
            final divs = readSellerDivs(accessMap, shopId);

            byKey['seller:$shopId:$uid'] = WorkerDirectoryItem(
              uid: uid,
              employeeId: empId,
              name:
                  _pickNonEmpty([
                    userMap?['displayName'],
                    userMap?['name'],
                    map['name'],
                    map['displayName'],
                  ]) ??
                  '',
              email: _pickNonEmpty([userMap?['email'], map['email']]) ?? '',
              photoUrl: _pickNonEmpty([
                userMap?['photoUrl'],
                userMap?['photo_url'],
                userMap?['avatarUrl'],
                map['photoUrl'],
                map['photo_url'],
              ]),
              bannerUrl: _pickNonEmpty([
                userMap?['bannerUrl'],
                userMap?['banner_url'],
                userMap?['coverUrl'],
                map['bannerUrl'],
                map['banner_url'],
              ]),
              roleLabel: _pickNonEmpty([map['role']]) ?? 'Seller Staff',
              shopOrDivision: shopId,
              active: map['active'] == true,
              isOwner: divs.contains(19),
              divisions: divs,
            );
            seenInShop.add(uid);
          }
        }

        final workers = shopMap['workers'];
        if (workers is Map) {
          for (final entry in workers.entries) {
            final uid = entry.key.toString().trim();
            if (uid.isEmpty || seenInShop.contains(uid)) continue;
            final rawVal = entry.value;
            if (rawVal == false) continue;

            final map = rawVal is Map
                ? Map<String, dynamic>.from(rawVal)
                : const <String, dynamic>{};
            final userMap = await getUserSafe(uid);
            final accessMap = await getAccessSafe(uid);
            final divs = readSellerDivs(accessMap, shopId);

            byKey['seller:$shopId:$uid'] = WorkerDirectoryItem(
              uid: uid,
              employeeId: uid,
              name:
                  _pickNonEmpty([
                    userMap?['displayName'],
                    userMap?['name'],
                    map['name'],
                    map['displayName'],
                  ]) ??
                  '',
              email: _pickNonEmpty([userMap?['email'], map['email']]) ?? '',
              photoUrl: _pickNonEmpty([
                userMap?['photoUrl'],
                userMap?['photo_url'],
                userMap?['avatarUrl'],
                map['photoUrl'],
              ]),
              bannerUrl: _pickNonEmpty([
                userMap?['bannerUrl'],
                userMap?['banner_url'],
                userMap?['coverUrl'],
              ]),
              roleLabel: _pickNonEmpty([map['role']]) ?? 'Seller Staff',
              shopOrDivision: shopId,
              active: map['active'] != false,
              isOwner: divs.contains(19),
              divisions: divs,
            );
            seenInShop.add(uid);
          }
        }
      }
    }

    final list = byKey.values.toList()
      ..sort((a, b) {
        if (a.isOwner != b.isOwner) return a.isOwner ? -1 : 1;
        return a.displayTitle.toLowerCase().compareTo(
          b.displayTitle.toLowerCase(),
        );
      });

    return ManagementDirectoryResult(workers: list, canRecruit: canRecruit);
  }

  /// Mendaftarkan pekerja baru (Divisi 1 dasar) ke Matrix atau `shopId`.
  static Future<void> recruitWorker({
    required String uid,
    required bool allowMatrixScope,
    String shopId = '',
  }) async {
    final nowIso = DateTime.now().toIso8601String();
    if (allowMatrixScope) {
      final userMap = await rtdbService
          .getMap('users/$uid')
          .catchError((_) => null);
      final displayName = _pickNonEmpty([
        userMap?['displayName'],
        userMap?['name'],
        userMap?['username'],
      ]);
      final email = _pickNonEmpty([userMap?['email']]);

      await rtdbService.updateData('uid_access/$uid', <String, Object?>{
        'uid': uid,
        'matrixEmployeeId': uid,
        'matrixActive': true,
        'divisions/1': true,
        'updatedAt': nowIso,
      });

      // Pastikan pekerja baru langsung tercatat di `matrix/employees`
      // agar langsung muncul di Daftar Pekerja & bisa diberi tugas Divisi 18.
      await rtdbService.updateData('matrix/employees/$uid', <String, Object?>{
        'uid': uid,
        'employeeId': uid,
        'displayName': ?displayName,
        'name': ?displayName,
        'email': ?email,
        'active': true,
        'updatedAt': nowIso,
      });
    } else if (shopId.isNotEmpty) {
      await rtdbService.setData('uid_access/$uid/sellerShops/$shopId', true);
      await rtdbService.setData(
        'uid_access/$uid/sellerDivisions/$shopId/1',
        true,
      );
      await rtdbService.setData('shopId/$shopId/workers/$uid', true);
    }
  }
}
