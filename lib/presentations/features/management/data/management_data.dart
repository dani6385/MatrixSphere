import 'package:shared_services/shared_services.dart';

/// Label peran ringkas berbasis **Divisi 1–20** (tanpa `management_roles.dart`).
String divisionRoleLabel(Set<int> divisions, {String? fallback}) {
  if (divisions.contains(20)) return 'Super Admin (D20)';
  if (divisions.contains(19)) return 'Owner (D19)';
  if (divisions.contains(18)) return 'Manager (D18)';
  if (divisions.contains(17)) return 'Auditor (D17)';
  final higher = divisions.where((d) => d >= 2 && d <= 16).toList()..sort();
  if (higher.isNotEmpty) {
    return 'Divisi ${higher.join(', ')}';
  }
  final cleanFallback = (fallback ?? '').trim();
  if (cleanFallback.isNotEmpty) return cleanFallback;
  return divisions.contains(1) ? 'Divisi 1 (Read-Only)' : 'Belum ada divisi';
}

/// Mode tampilan daftar pekerja: baris (`list`) atau kartu (`grid`).
enum ManagementViewMode { list, grid }

/// Item ringkas untuk tampilan Daftar Pekerja (List / Grid).
class WorkerDirectoryItem {
  final String uid;
  final String employeeId;
  final String name;
  final String email;
  final String? photoUrl;
  final String? bannerUrl;
  final String roleLabel;
  final String shopOrDivision;
  final bool active;
  final bool isOwner;
  final Set<int> divisions;

  const WorkerDirectoryItem({
    required this.uid,
    this.employeeId = '',
    this.name = '',
    this.email = '',
    this.photoUrl,
    this.bannerUrl,
    this.roleLabel = 'Staff',
    this.shopOrDivision = '-',
    this.active = true,
    this.isOwner = false,
    this.divisions = const <int>{1},
  });

  String get displayTitle {
    final trimmed = name.trim();
    if (trimmed.isNotEmpty) return trimmed;
    if (email.trim().isNotEmpty) return email.trim();
    return 'Pekerja ($uid)';
  }

  String get initials {
    final clean = displayTitle.trim();
    if (clean.isEmpty) return 'P';
    final parts = clean.split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    if (parts.length >= 2) {
      return '${parts.first[0]}${parts.elementAt(1)[0]}'.toUpperCase();
    }
    return clean[0].toUpperCase();
  }
}

class ManagedUserRecord {
  final String uid;
  final String email;
  final String displayName;
  final String? photoUrl;
  final String? bannerUrl;
  final String? matrixEmployeeId;
  final bool matrixActive;
  final String? appKey;
  final List<String> sellerShopIds;
  final Set<int> matrixDivisions;
  final Map<String, Set<int>> sellerDivisionsByShop;
  final String? note;
  final String? updatedAt;

  const ManagedUserRecord({
    required this.uid,
    this.email = '',
    this.displayName = '',
    this.photoUrl,
    this.bannerUrl,
    this.matrixEmployeeId,
    this.matrixActive = false,
    this.appKey,
    this.sellerShopIds = const <String>[],
    this.matrixDivisions = const <int>{1},
    this.sellerDivisionsByShop = const <String, Set<int>>{},
    this.note,
    this.updatedAt,
  });

  bool get looksLikeSellerEmployeeId {
    final id = (matrixEmployeeId ?? '').trim();
    return id.startsWith('EMP_') || id.toUpperCase().contains('SELLER_SPHERE');
  }

  bool get isMatrixMember =>
      matrixActive &&
      (matrixEmployeeId ?? '').trim().isNotEmpty &&
      !looksLikeSellerEmployeeId &&
      (appKey == null || appKey!.isEmpty || appKey == 'matrix_sphere');

  ManagedUserRecord copyWith({
    String? uid,
    String? email,
    String? displayName,
    String? photoUrl,
    String? bannerUrl,
    String? matrixEmployeeId,
    bool? matrixActive,
    String? appKey,
    List<String>? sellerShopIds,
    Set<int>? matrixDivisions,
    Map<String, Set<int>>? sellerDivisionsByShop,
    String? note,
    String? updatedAt,
  }) {
    return ManagedUserRecord(
      uid: uid ?? this.uid,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      photoUrl: photoUrl ?? this.photoUrl,
      bannerUrl: bannerUrl ?? this.bannerUrl,
      matrixEmployeeId: matrixEmployeeId ?? this.matrixEmployeeId,
      matrixActive: matrixActive ?? this.matrixActive,
      appKey: appKey ?? this.appKey,
      sellerShopIds: sellerShopIds ?? this.sellerShopIds,
      matrixDivisions: matrixDivisions ?? this.matrixDivisions,
      sellerDivisionsByShop:
          sellerDivisionsByShop ?? this.sellerDivisionsByShop,
      note: note ?? this.note,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  static String? _pickNonEmpty(List<Object?> candidates) {
    for (final item in candidates) {
      final value = item?.toString().trim() ?? '';
      if (value.isNotEmpty) return value;
    }
    return null;
  }

  factory ManagedUserRecord.fromRtdb({
    required String uid,
    Map<String, dynamic>? accessMap,
    Map<String, dynamic>? employeeMap,
    Map<String, dynamic>? userMap,
  }) {
    final access = accessMap ?? const <String, dynamic>{};
    final emp = employeeMap ?? const <String, dynamic>{};
    final user = userMap ?? const <String, dynamic>{};

    final shopsRaw = access['sellerShops'];
    final shopIds = <String>[];
    if (shopsRaw is Map) {
      for (final entry in shopsRaw.entries) {
        final key = entry.key.toString().trim();
        if (key.isNotEmpty && entry.value == true) shopIds.add(key);
      }
    } else if (shopsRaw is Iterable) {
      for (final item in shopsRaw) {
        final val = item?.toString().trim() ?? '';
        if (val.isNotEmpty) shopIds.add(val);
      }
    }

    final empIdRaw =
        _pickNonEmpty([access['matrixEmployeeId'], emp['employeeId']]) ?? '';

    final matrixDivs = normalizeDivisionsWithBasic(
      parseDivisionIds(access['divisions']),
    );
    final sellerDivsByShop = <String, Set<int>>{};
    final rawSellerDivs = access['sellerDivisions'];
    if (rawSellerDivs is Map) {
      final hasNestedShopMap = rawSellerDivs.values.any(
        (value) => value is List || value is Map,
      );
      if (hasNestedShopMap) {
        for (final entry in rawSellerDivs.entries) {
          final shopKey = entry.key.toString().trim();
          if (shopKey.isEmpty) continue;
          sellerDivsByShop[shopKey] = normalizeDivisionsWithBasic(
            parseDivisionIds(entry.value),
          );
        }
      } else if (shopIds.isNotEmpty) {
        final flat = parseDivisionIds(rawSellerDivs);
        if (flat.isNotEmpty) {
          sellerDivsByShop[shopIds.first] = normalizeDivisionsWithBasic(flat);
        }
      }
    } else if (rawSellerDivs is List && shopIds.isNotEmpty) {
      final flat = parseDivisionIds(rawSellerDivs);
      if (flat.isNotEmpty) {
        sellerDivsByShop[shopIds.first] = normalizeDivisionsWithBasic(flat);
      }
    }

    return ManagedUserRecord(
      uid: uid,
      email:
          _pickNonEmpty([user['email'], access['email'], emp['email']]) ?? '',
      displayName:
          _pickNonEmpty([
            user['displayName'],
            user['name'],
            access['displayName'],
            emp['name'],
            emp['displayName'],
          ]) ??
          '',
      photoUrl: _pickNonEmpty([
        user['photoUrl'],
        user['photo_url'],
        user['avatarUrl'],
        emp['photoUrl'],
        emp['photo_url'],
        access['photoUrl'],
      ]),
      bannerUrl: _pickNonEmpty([
        user['bannerUrl'],
        user['banner_url'],
        user['coverUrl'],
        emp['bannerUrl'],
        emp['banner_url'],
        access['bannerUrl'],
      ]),
      matrixEmployeeId: empIdRaw.isEmpty ? null : empIdRaw,
      matrixActive: emp['active'] == true || access['matrixActive'] == true,
      appKey: (emp['appKey'] ?? access['appKey'])?.toString().trim(),
      sellerShopIds: shopIds,
      matrixDivisions: matrixDivs,
      sellerDivisionsByShop: sellerDivsByShop,
      note: _pickNonEmpty([access['approvalNote'], access['note']]),
      updatedAt: _pickNonEmpty([access['updatedAt'], emp['updatedAt']]),
    );
  }

  Map<String, dynamic> toUidAccessPatch({
    bool includeMatrixMeta = true,
    bool includeMatrixDivisions = true,
    bool includeSellerMeta = true,
    bool includeSellerDivisions = true,
  }) {
    final shopsMap = <String, bool>{
      for (final shopId in sellerShopIds) shopId: true,
    };
    final normalizedMatrix = normalizeDivisionsWithBasic(matrixDivisions);
    final sortedMatrix = normalizedMatrix.toList()..sort();
    final matrixDivisionsMap = <String, bool>{
      for (final div in sortedMatrix) '$div': true,
    };
    final sellerDivisionsMap = <String, Map<String, bool>>{
      for (final shopId in sellerShopIds)
        shopId: <String, bool>{
          for (final div in (normalizeDivisionsWithBasic(
            sellerDivisionsByShop[shopId] ?? const <int>{},
          ).toList()..sort()))
            '$div': true,
        },
    };

    return <String, dynamic>{
      if (includeMatrixMeta && matrixEmployeeId != null)
        'matrixEmployeeId': matrixEmployeeId,
      if (includeMatrixDivisions) ...{
        'matrixActive': matrixActive,
        'divisions': matrixDivisionsMap,
      },
      if (includeSellerMeta) 'sellerShops': shopsMap,
      if (includeSellerDivisions) 'sellerDivisions': sellerDivisionsMap,
      if (note != null && note!.isNotEmpty) 'approvalNote': note,
      'updatedAt': DateTime.now().toIso8601String(),
    };
  }
}
