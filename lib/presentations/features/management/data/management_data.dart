import 'package:shared_services/shared_services.dart';

import '../widgets/management_roles.dart';

class ManagedUserRecord {
  final String uid;
  final String email;
  final String displayName;
  final String? matrixEmployeeId;
  final bool matrixActive;
  final MatrixManagementRole matrixRole;
  final String? appKey;
  final SellerApprovalStatus sellerStatus;
  final List<String> sellerShopIds;
  final Set<int> matrixDivisions;
  final Map<String, Set<int>> sellerDivisionsByShop;
  final String? note;
  final String? updatedAt;

  const ManagedUserRecord({
    required this.uid,
    this.email = '',
    this.displayName = '',
    this.matrixEmployeeId,
    this.matrixActive = false,
    this.matrixRole = MatrixManagementRole.matrixStaff,
    this.appKey,
    this.sellerStatus = SellerApprovalStatus.pending,
    this.sellerShopIds = const <String>[],
    this.matrixDivisions = const <int>{},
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
    String? matrixEmployeeId,
    bool? matrixActive,
    MatrixManagementRole? matrixRole,
    String? appKey,
    SellerApprovalStatus? sellerStatus,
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
      matrixEmployeeId: matrixEmployeeId ?? this.matrixEmployeeId,
      matrixActive: matrixActive ?? this.matrixActive,
      matrixRole: matrixRole ?? this.matrixRole,
      appKey: appKey ?? this.appKey,
      sellerStatus: sellerStatus ?? this.sellerStatus,
      sellerShopIds: sellerShopIds ?? this.sellerShopIds,
      matrixDivisions: matrixDivisions ?? this.matrixDivisions,
      sellerDivisionsByShop:
          sellerDivisionsByShop ?? this.sellerDivisionsByShop,
      note: note ?? this.note,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  factory ManagedUserRecord.fromRtdb({
    required String uid,
    Map<String, dynamic>? accessMap,
    Map<String, dynamic>? employeeMap,
  }) {
    final access = accessMap ?? const <String, dynamic>{};
    final emp = employeeMap ?? const <String, dynamic>{};

    final shopsRaw = access['sellerShops'];
    final shopIds = <String>[];
    if (shopsRaw is Map) {
      for (final entry in shopsRaw.entries) {
        final key = entry.key.toString().trim();
        if (key.isNotEmpty) shopIds.add(key);
      }
    } else if (shopsRaw is Iterable) {
      for (final item in shopsRaw) {
        final val = item?.toString().trim() ?? '';
        if (val.isNotEmpty) shopIds.add(val);
      }
    }

    final empIdRaw =
        (access['matrixEmployeeId'] ?? emp['employeeId'] ?? '')
            .toString()
            .trim();

    final matrixDivs = parseDivisionIds(access['divisions']);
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
          sellerDivsByShop[shopKey] = parseDivisionIds(entry.value);
        }
      } else if (shopIds.isNotEmpty) {
        final flat = parseDivisionIds(rawSellerDivs);
        if (flat.isNotEmpty) {
          sellerDivsByShop[shopIds.first] = flat;
        }
      }
    } else if (rawSellerDivs is List && shopIds.isNotEmpty) {
      final flat = parseDivisionIds(rawSellerDivs);
      if (flat.isNotEmpty) {
        sellerDivsByShop[shopIds.first] = flat;
      }
    }

    return ManagedUserRecord(
      uid: uid,
      email: (access['email'] ?? emp['email'] ?? '').toString().trim(),
      displayName:
          (access['displayName'] ?? emp['name'] ?? emp['displayName'] ?? '')
              .toString()
              .trim(),
      matrixEmployeeId: empIdRaw.isEmpty ? null : empIdRaw,
      matrixActive: emp['active'] == true || access['matrixActive'] == true,
      matrixRole: MatrixManagementRole.fromRaw(
        (emp['role'] ?? access['matrixRole'])?.toString(),
      ),
      appKey: (emp['appKey'] ?? access['appKey'])?.toString().trim(),
      sellerStatus: SellerApprovalStatus.fromRaw(
        (access['sellerApprovalStatus'] ?? access['sellerStatus'])?.toString(),
      ),
      sellerShopIds: shopIds,
      matrixDivisions: matrixDivs,
      sellerDivisionsByShop: sellerDivsByShop,
      note: (access['approvalNote'] ?? access['note'])?.toString().trim(),
      updatedAt: (access['updatedAt'] ?? emp['updatedAt'])?.toString().trim(),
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
        if ((sellerDivisionsByShop[shopId] ?? const <int>{}).isNotEmpty)
          shopId: <String, bool>{
            for (final div in (normalizeDivisionsWithBasic(
              sellerDivisionsByShop[shopId]!,
            ).toList()..sort()))
              '$div': true,
          },
    };

    return <String, dynamic>{
      if (includeMatrixMeta) ...{
        if (matrixEmployeeId != null) 'matrixEmployeeId': matrixEmployeeId,
        'matrixRole': matrixRole.key,
      },
      if (includeMatrixDivisions) ...{
        'matrixActive': matrixActive,
        'divisions': matrixDivisionsMap,
      },
      if (includeSellerMeta) ...{
        'sellerApprovalStatus': sellerStatus.key,
        'sellerShops': shopsMap,
      },
      if (includeSellerDivisions) 'sellerDivisions': sellerDivisionsMap,
      if (note != null && note!.isNotEmpty) 'approvalNote': note,
      'updatedAt': DateTime.now().toIso8601String(),
    };
  }
}
