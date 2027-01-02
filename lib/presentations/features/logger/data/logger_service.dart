import 'package:flutter/material.dart';
import 'package:shared_core/shared_core.dart';
import 'package:shared_services/shared_services.dart';

/// Ruang lingkup pembacaan log:
/// - [matrix]: Approval (D9), Pelanggaran (D8), dan Komplain tak ditindak (D7).
/// - [seller]: Orderan pembeli yang diambil pekerja toko & komplain toko.
enum LoggerScope { matrix, seller }

/// Kategori aktivitas/interaksi UID yang dipantau pada Logger Screen.
enum LoggerCategory {
  approval,
  violation,
  unhandledComplaint,
  orderHandled,
  topup,
}

extension LoggerCategoryX on LoggerCategory {
  String get label => switch (this) {
        LoggerCategory.approval => 'Approval',
        LoggerCategory.violation => 'Pelanggaran',
        LoggerCategory.unhandledComplaint => 'Komplain Tak Ditindak',
        LoggerCategory.orderHandled => 'Order Diambil',
        LoggerCategory.topup => 'Top Up',
      };

  Color get color => switch (this) {
        LoggerCategory.approval => Colors.green,
        LoggerCategory.violation => Colors.red.shade800,
        LoggerCategory.unhandledComplaint => Colors.orange.shade800,
        LoggerCategory.orderHandled => Colors.teal,
        LoggerCategory.topup => Colors.blue.shade700,
      };

  IconData get icon => switch (this) {
        LoggerCategory.approval => Icons.verified_user_outlined,
        LoggerCategory.violation => Icons.gavel_rounded,
        LoggerCategory.unhandledComplaint => Icons.report_problem_outlined,
        LoggerCategory.orderHandled => Icons.shopping_bag_outlined,
        LoggerCategory.topup => Icons.account_balance_wallet_outlined,
      };
}

/// Satu catatan interaksi UID (Approval, Pelanggaran, Komplain Seller
/// yang belum ditindaklanjuti, atau Order pembeli yang diambil pekerja).
class LoggerEntry {
  final String id;
  final LoggerCategory category;
  final String actorUid;
  final String actorName;
  final String? actorUsername;
  final String? actorEmail;
  final String? actorPhotoUrl;
  final List<int> actorDivisions;
  final String? shopId;
  final String shopName;
  final String status;
  final String summary;
  final String? note;
  final int timestampMs;
  final bool isUnhandled;

  const LoggerEntry({
    required this.id,
    required this.category,
    required this.actorUid,
    required this.actorName,
    this.actorUsername,
    this.actorEmail,
    this.actorPhotoUrl,
    this.actorDivisions = const <int>[],
    this.shopId,
    required this.shopName,
    required this.status,
    required this.summary,
    this.note,
    required this.timestampMs,
    this.isUnhandled = false,
  });

  /// Label tampilan singkat tanpa menampilkan UID mentah (prioritas: `@username`,
  /// lalu email, lalu nama).
  String get actorHandle {
    if (actorUid == 'unassigned') return 'Belum ditugaskan';
    if (actorUsername != null && actorUsername!.isNotEmpty) {
      return '@$actorUsername';
    }
    if (actorEmail != null && actorEmail!.isNotEmpty) return actorEmail!;
    return actorName;
  }

  String get timeLabel {
    final dt = DateFormatter.fromTimestampMs(timestampMs);
    if (dt == null) return '-';
    return DateFormatter.formatDateTime(dt);
  }

  String get relativeTimeLabel {
    final dt = DateFormatter.fromTimestampMs(timestampMs);
    if (dt == null) return '-';
    return DateFormatter.formatRelative(dt);
  }
}

/// Ringkasan interaksi seluruh kategori yang dikelompokkan per UID.
class LoggerUidSummary {
  final String uid;
  final String name;
  final String? username;
  final String? email;
  final String? photoUrl;
  final List<int> divisions;
  final int approvalCount;
  final int violationCount;
  final int unhandledComplaintCount;
  final int orderCount;
  final int topupCount;
  final int lastTimestampMs;
  final List<LoggerEntry> entries;

  const LoggerUidSummary({
    required this.uid,
    required this.name,
    this.username,
    this.email,
    this.photoUrl,
    required this.divisions,
    required this.approvalCount,
    required this.violationCount,
    required this.unhandledComplaintCount,
    this.orderCount = 0,
    this.topupCount = 0,
    required this.lastTimestampMs,
    required this.entries,
  });

  String get handle {
    if (uid == 'unassigned') return 'Belum ditugaskan';
    if (username != null && username!.isNotEmpty) return '@$username';
    if (email != null && email!.isNotEmpty) return email!;
    return name;
  }

  int get totalCount => entries.length;
}

class LoggerLoadResult {
  final List<LoggerEntry> entries;
  final List<LoggerUidSummary> summaries;
  final int approvalTotal;
  final int violationTotal;
  final int unhandledComplaintTotal;
  final int orderTotal;
  final int unassignedOrderTotal;
  final int topupTotal;

  const LoggerLoadResult({
    required this.entries,
    required this.summaries,
    required this.approvalTotal,
    required this.violationTotal,
    required this.unhandledComplaintTotal,
    this.orderTotal = 0,
    this.unassignedOrderTotal = 0,
    this.topupTotal = 0,
  });
}

/// Mengambil dan menggabungkan log interaksi UID dari RTDB:
/// - **Matrix**: `approvals/shops`, `violations/shops`, `complaints/shops` & `complaints`.
/// - **Seller**: `orders/$shopId` (`assignedWorkerUid` / `createdByUid` / `logs`)
///   dan `complaints/shops/$shopId`, menggunakan profil pekerja dari
///   `shopId/$shopId/employees` & `shopId/$shopId/workers` (tanpa membaca root `users`).
class LoggerService {
  LoggerService._();

  static const Set<String> _resolvedComplaintStatuses = <String>{
    'resolved',
    'selesai',
    'closed',
    'done',
    'handled',
    'ditindak',
  };

  static Future<Map<String, dynamic>?> _safeGetMap(String path) async {
    try {
      return await rtdbService.getMap(path);
    } catch (_) {
      return null;
    }
  }

  static Future<LoggerLoadResult> loadAll({
    LoggerScope scope = LoggerScope.matrix,
    String? shopId,
  }) {
    if (scope == LoggerScope.seller) {
      return _loadSellerLogs(shopId?.trim() ?? '');
    }
    return _loadMatrixLogs();
  }

  static LoggerLoadResult _buildResult(List<LoggerEntry> entries) {
    entries.sort((a, b) => b.timestampMs.compareTo(a.timestampMs));

    final grouped = <String, List<LoggerEntry>>{};
    for (final entry in entries) {
      grouped.putIfAbsent(entry.actorUid, () => <LoggerEntry>[]).add(entry);
    }

    final summaries = grouped.entries.map((group) {
      final list = group.value;
      final first = list.first;
      return LoggerUidSummary(
        uid: group.key,
        name: first.actorName,
        username: first.actorUsername,
        email: first.actorEmail,
        photoUrl: first.actorPhotoUrl,
        divisions: first.actorDivisions,
        approvalCount: list
            .where((e) => e.category == LoggerCategory.approval)
            .length,
        violationCount: list
            .where((e) => e.category == LoggerCategory.violation)
            .length,
        unhandledComplaintCount: list
            .where((e) => e.category == LoggerCategory.unhandledComplaint)
            .length,
        orderCount: list
            .where((e) => e.category == LoggerCategory.orderHandled)
            .length,
        topupCount: list
            .where((e) => e.category == LoggerCategory.topup)
            .length,
        lastTimestampMs: first.timestampMs,
        entries: list,
      );
    }).toList()
      ..sort((a, b) {
        final cmp = b.totalCount.compareTo(a.totalCount);
        return cmp != 0
            ? cmp
            : b.lastTimestampMs.compareTo(a.lastTimestampMs);
      });

    return LoggerLoadResult(
      entries: entries,
      summaries: summaries,
      approvalTotal: entries
          .where((e) => e.category == LoggerCategory.approval)
          .length,
      violationTotal: entries
          .where((e) => e.category == LoggerCategory.violation)
          .length,
      unhandledComplaintTotal: entries
          .where((e) => e.category == LoggerCategory.unhandledComplaint)
          .length,
      orderTotal: entries
          .where((e) => e.category == LoggerCategory.orderHandled)
          .length,
      unassignedOrderTotal: entries
          .where(
            (e) =>
                e.category == LoggerCategory.orderHandled &&
                e.actorUid == 'unassigned',
          )
          .length,
      topupTotal: entries
          .where((e) => e.category == LoggerCategory.topup)
          .length,
    );
  }

  /// Mode Seller Sphere: melacak siapa yang mengambil/memproses orderan pembeli
  /// dan komplain toko yang belum ditindak tanpa membaca root `users`.
  static Future<LoggerLoadResult> _loadSellerLogs(String shopId) async {
    if (shopId.isEmpty) {
      return const LoggerLoadResult(
        entries: <LoggerEntry>[],
        summaries: <LoggerUidSummary>[],
        approvalTotal: 0,
        violationTotal: 0,
        unhandledComplaintTotal: 0,
      );
    }

    final results = await Future.wait<Map<String, dynamic>?>([
      _safeGetMap('orders/$shopId'),
      _safeGetMap('complaints/shops/$shopId'),
      _safeGetMap('shopId/$shopId'),
      _safeGetMap('shopId/$shopId/employees'),
      _safeGetMap('shopId/$shopId/workers'),
    ]);

    final ordersRoot = results[0] ?? const <String, dynamic>{};
    final complaintsRoot = results[1] ?? const <String, dynamic>{};
    final shopMap = results[2] ?? const <String, dynamic>{};
    final employeesRoot = results[3] ?? const <String, dynamic>{};
    final workersRoot = results[4] ?? const <String, dynamic>{};

    final profile = SafeParse.asStringMap(shopMap['company_profile']);
    final shopName = SafeParse.asString(
      profile['name'] ??
          profile['companyName'] ??
          shopMap['name'] ??
          shopMap['shopName'],
      fallback: 'Toko $shopId',
    );

    // Bangun lookup pekerja toko dari `employees` dan `workers`.
    final workerProfiles =
        <
          String,
          ({
            String name,
            String? username,
            String? photoUrl,
            List<int> divisions,
          })
        >{};

    void indexStaffMap(Map<String, dynamic> source) {
      source.forEach((key, raw) {
        final map = SafeParse.asStringMap(raw);
        if (map.isEmpty) return;
        final uid = SafeParse.asString(map['uid'], fallback: key);
        if (uid.isEmpty) return;
        final name = SafeParse.asString(
          map['displayName'] ?? map['name'] ?? map['workerName'],
        );
        final username = SafeParse.asString(
          map['username'] ?? map['handle'],
        ).replaceFirst(RegExp(r'^@+'), '');
        final photoUrl = SafeParse.asString(
          map['photoUrl'] ?? map['photoURL'],
        );
        final divisions = parseDivisionIds(map['divisions']).toList()..sort();
        final existing = workerProfiles[uid];
        workerProfiles[uid] = (
          name: name.isNotEmpty ? name : (existing?.name ?? ''),
          username: username.isNotEmpty ? username : existing?.username,
          photoUrl: photoUrl.isNotEmpty ? photoUrl : existing?.photoUrl,
          divisions: divisions.isNotEmpty
              ? divisions
              : (existing?.divisions ?? const <int>[]),
        );
      });
    }

    indexStaffMap(employeesRoot);
    indexStaffMap(workersRoot);

    final entries = <LoggerEntry>[];
    final seenKeys = <String>{};

    void addOrderEntry({
      required String uniqueKey,
      required String id,
      required String actorUid,
      required String fallbackName,
      required String status,
      required String summary,
      String? note,
      required int timestampMs,
      bool isUnhandled = false,
    }) {
      if (!seenKeys.add(uniqueKey)) return;
      final cleanUid = actorUid.trim().isNotEmpty
          ? actorUid.trim()
          : 'unassigned';
      final profileInfo = workerProfiles[cleanUid];
      final resolvedName = cleanUid == 'unassigned'
          ? 'Belum Diambil Pekerja'
          : (profileInfo?.name.isNotEmpty == true
                ? profileInfo!.name
                : (fallbackName.trim().isNotEmpty
                      ? fallbackName.trim()
                      : cleanUid));

      entries.add(
        LoggerEntry(
          id: id,
          category: LoggerCategory.orderHandled,
          actorUid: cleanUid,
          actorName: resolvedName,
          actorUsername: cleanUid == 'unassigned'
              ? null
              : profileInfo?.username,
          actorPhotoUrl: cleanUid == 'unassigned'
              ? null
              : profileInfo?.photoUrl,
          actorDivisions: cleanUid == 'unassigned'
              ? const <int>[]
              : (profileInfo?.divisions ?? const <int>[]),
          shopId: shopId,
          shopName: shopName,
          status: status,
          summary: summary,
          note: (note != null && note.trim().isNotEmpty) ? note.trim() : null,
          timestampMs: timestampMs,
          isUnhandled: isUnhandled,
        ),
      );
    }

    // 1. Order pembeli (`orders/$shopId`)
    ordersRoot.forEach((orderKey, raw) {
      final map = SafeParse.asStringMap(raw);
      if (map.isEmpty) return;
      final orderId = SafeParse.asString(map['orderId'], fallback: orderKey);
      final buyerName = SafeParse.asString(
        map['buyerName'] ?? map['customerName'],
        fallback: 'Pembeli',
      );
      final totalAmount = SafeParse.asNum(map['totalAmount']);
      final totalQty = SafeParse.asInt(map['totalQuantity']);
      final status = SafeParse.asString(
        map['status'],
        fallback: 'pending',
      ).toLowerCase();
      final totalLabel = totalAmount > 0
          ? ' • ${CurrencyFormatter.formatRupiah(totalAmount)}'
          : '';
      final qtyLabel = totalQty > 0 ? ' ($totalQty item)' : '';
      final noteParts = <String>[
        if (SafeParse.asString(map['note']).isNotEmpty)
          SafeParse.asString(map['note']),
        if (SafeParse.asString(map['channel']).isNotEmpty)
          'Channel: ${SafeParse.asString(map['channel'])}',
      ];

      final logsMap = SafeParse.asStringMap(map['logs']);
      if (logsMap.isNotEmpty) {
        logsMap.forEach((logId, logRaw) {
          final log = SafeParse.asStringMap(logRaw);
          if (log.isEmpty) return;
          final actorUid = SafeParse.asString(
            log['actorUid'] ?? log['workerUid'] ?? map['assignedWorkerUid'],
          );
          final action = SafeParse.asString(
            log['action'] ?? log['title'],
            fallback: 'Memproses order',
          );
          addOrderEntry(
            uniqueKey: 'ord::$orderId::$logId',
            id: '$orderId-$logId',
            actorUid: actorUid,
            fallbackName: SafeParse.asString(
              log['actorName'] ?? map['assignedWorkerName'],
            ),
            status: SafeParse.asString(log['status'], fallback: status),
            summary: '$action #$orderId • $buyerName$qtyLabel$totalLabel',
            note: SafeParse.asString(log['note']),
            timestampMs:
                SafeParse.asTimestampMs(
                  log['createdAt'] ?? log['timestamp'] ?? map['updatedAt'],
                ) ??
                0,
            isUnhandled: actorUid.isEmpty,
          );
        });
      }

      final assignedUid = SafeParse.asString(
        map['assignedWorkerUid'] ?? map['handledByUid'] ?? map['createdByUid'],
      );
      final assignedName = SafeParse.asString(
        map['assignedWorkerName'] ?? map['handledByName'],
      );
      final isUnassigned = assignedUid.isEmpty;

      addOrderEntry(
        uniqueKey: 'ord::$orderId::current',
        id: orderId,
        actorUid: assignedUid,
        fallbackName: assignedName,
        status: status,
        summary: isUnassigned
            ? 'Order #$orderId belum diambil • $buyerName$qtyLabel$totalLabel'
            : 'Order #$orderId • $buyerName$qtyLabel$totalLabel',
        note: noteParts.join(' • '),
        timestampMs:
            SafeParse.asTimestampMs(map['updatedAt'] ?? map['createdAt']) ?? 0,
        isUnhandled: isUnassigned,
      );
    });

    // 2. Komplain toko yang belum ditindak (`complaints/shops/$shopId`)
    complaintsRoot.forEach((complaintId, raw) {
      final map = SafeParse.asStringMap(raw);
      if (map.isEmpty) return;
      final status = SafeParse.asString(
        map['status'],
        fallback: 'pending',
      ).toLowerCase();
      final isResolved =
          _resolvedComplaintStatuses.contains(status) || map['handled'] == true;
      if (isResolved) return;

      final actorUid = SafeParse.asString(
        map['assignedToUid'] ??
            map['handlerUid'] ??
            map['sellerUid'] ??
            map['ownerUid'] ??
            shopMap['ownerId'] ??
            shopMap['ownerUid'],
      );
      final cleanUid = actorUid.isNotEmpty ? actorUid : 'unassigned';
      final profileInfo = workerProfiles[cleanUid];

      entries.add(
        LoggerEntry(
          id: complaintId,
          category: LoggerCategory.unhandledComplaint,
          actorUid: cleanUid,
          actorName: cleanUid == 'unassigned'
              ? 'Belum Ditugaskan'
              : (profileInfo?.name.isNotEmpty == true
                    ? profileInfo!.name
                    : 'Pekerja Toko'),
          actorUsername: cleanUid == 'unassigned'
              ? null
              : profileInfo?.username,
          actorPhotoUrl: cleanUid == 'unassigned'
              ? null
              : profileInfo?.photoUrl,
          actorDivisions: cleanUid == 'unassigned'
              ? const <int>[]
              : (profileInfo?.divisions ?? const <int>[]),
          shopId: shopId,
          shopName: shopName,
          status: status,
          summary: SafeParse.asString(
            map['title'] ?? map['subject'] ?? map['reason'],
            fallback: 'Komplain pembeli belum ditindak',
          ),
          note: SafeParse.asString(
            map['message'] ?? map['description'] ?? map['note'],
          ).isNotEmpty
              ? SafeParse.asString(
                  map['message'] ?? map['description'] ?? map['note'],
                )
              : null,
          timestampMs:
              SafeParse.asTimestampMs(
                map['createdAt'] ?? map['updatedAt'] ?? map['timestamp'],
              ) ??
              0,
          isUnhandled: true,
        ),
      );
    });

    return _buildResult(entries);
  }

  static Future<LoggerLoadResult> _loadMatrixLogs() async {
    final results = await Future.wait<Map<String, dynamic>?>([
      _safeGetMap('approvals/shops'),
      _safeGetMap('violations/shops'),
      _safeGetMap('complaints/shops'),
      _safeGetMap('complaints'),
      _safeGetMap('shopId'),
      _safeGetMap('users'),
      _safeGetMap('uid_access'),
      _safeGetMap('matrix_cashflow'),
    ]);

    final approvalsRoot = results[0] ?? const <String, dynamic>{};
    final violationsRoot = results[1] ?? const <String, dynamic>{};
    final shopComplaintsRoot = results[2] ?? const <String, dynamic>{};
    final genericComplaintsRoot = results[3] ?? const <String, dynamic>{};
    final shopsRoot = results[4] ?? const <String, dynamic>{};
    final usersRoot = results[5] ?? const <String, dynamic>{};
    final accessRoot = results[6] ?? const <String, dynamic>{};
    final cashflowRoot = results[7] ?? const <String, dynamic>{};

    final entries = <LoggerEntry>[];
    final seenKeys = <String>{};

    String resolveShopName(String? shopId) {
      if (shopId == null || shopId.isEmpty) return 'Toko tidak tercatat';
      final shopMap = SafeParse.asStringMap(shopsRoot[shopId]);
      final profile = SafeParse.asStringMap(shopMap['company_profile']);
      return SafeParse.asString(
        profile['name'] ??
            profile['companyName'] ??
            shopMap['name'] ??
            shopMap['shopName'],
        fallback: 'Toko $shopId',
      );
    }

    ({
      String name,
      String? username,
      String? email,
      String? photoUrl,
      List<int> divisions,
    }) resolveUser(String uid) {
      final userMap = SafeParse.asStringMap(usersRoot[uid]);
      final accessMap = SafeParse.asStringMap(accessRoot[uid]);
      final divisions = parseDivisionIds(accessMap['divisions']).toList()
        ..sort();
      final username = SafeParse.asString(
        userMap['username'],
      ).replaceFirst(RegExp(r'^@+'), '');
      final name = SafeParse.asString(
        userMap['displayName'] ??
            userMap['name'] ??
            (username.isNotEmpty ? username : null),
        fallback: 'Pengguna',
      );
      final email = SafeParse.asString(userMap['email']);
      final photoUrl = SafeParse.asString(
        userMap['photoUrl'] ?? userMap['photoURL'],
      );
      return (
        name: name,
        username: username.isNotEmpty ? username : null,
        email: email.isNotEmpty ? email : null,
        photoUrl: photoUrl.isNotEmpty ? photoUrl : null,
        divisions: divisions,
      );
    }

    void addEntry({
      required String uniqueKey,
      required String id,
      required LoggerCategory category,
      required String actorUid,
      required String? shopId,
      required String status,
      required String summary,
      String? note,
      required int timestampMs,
      bool isUnhandled = false,
    }) {
      if (!seenKeys.add(uniqueKey)) return;
      final cleanUid = actorUid.trim().isNotEmpty
          ? actorUid.trim()
          : 'unassigned';
      final user = resolveUser(cleanUid);
      entries.add(
        LoggerEntry(
          id: id,
          category: category,
          actorUid: cleanUid,
          actorName: cleanUid == 'unassigned'
              ? 'Belum Ditugaskan / Tidak Tercatat'
              : user.name,
          actorUsername: cleanUid == 'unassigned' ? null : user.username,
          actorEmail: cleanUid == 'unassigned' ? null : user.email,
          actorPhotoUrl: cleanUid == 'unassigned' ? null : user.photoUrl,
          actorDivisions: cleanUid == 'unassigned'
              ? const <int>[]
              : user.divisions,
          shopId: (shopId != null && shopId.isNotEmpty) ? shopId : null,
          shopName: resolveShopName(shopId),
          status: status,
          summary: summary,
          note: (note != null && note.trim().isNotEmpty) ? note.trim() : null,
          timestampMs: timestampMs,
          isUnhandled: isUnhandled,
        ),
      );
    }

    // 1. Interaksi APPROVAL (Divisi 9)
    approvalsRoot.forEach((shopId, wrapperRaw) {
      final wrapper = SafeParse.asStringMap(wrapperRaw);
      final history = SafeParse.asStringMap(wrapper['history']);
      var added = false;

      history.forEach((approvalId, entryRaw) {
        final map = SafeParse.asStringMap(entryRaw);
        final actorUid = SafeParse.asString(
          map['approvedByUid'] ?? map['verifiedBy'],
        );
        if (actorUid.isEmpty) return;
        final status = SafeParse.asString(
          map['status'],
          fallback: map['approved'] == true ? 'approved' : 'pending',
        ).toLowerCase();
        final label = switch (status) {
          'approved' || 'verified' || 'active' => 'Menyetujui toko',
          'banned' => 'Tindakan banned toko',
          'rejected' || 'revoked' || 'suspended' => 'Menolak toko',
          _ => 'Keputusan approval ($status)',
        };
        addEntry(
          uniqueKey: 'apr::$shopId::$approvalId',
          id: approvalId,
          category: LoggerCategory.approval,
          actorUid: actorUid,
          shopId: shopId,
          status: status,
          summary: label,
          note: SafeParse.asString(map['note']),
          timestampMs:
              SafeParse.asTimestampMs(map['approvedAt'] ?? map['verifiedAt']) ??
              0,
        );
        added = true;
      });

      if (!added) {
        final latest = SafeParse.asStringMap(wrapper['latestApproval']);
        final actorUid = SafeParse.asString(
          latest['approvedByUid'] ?? latest['verifiedBy'],
        );
        if (actorUid.isNotEmpty) {
          final status = SafeParse.asString(
            latest['status'],
            fallback: latest['approved'] == true ? 'approved' : 'pending',
          ).toLowerCase();
          addEntry(
            uniqueKey: 'apr::$shopId::latest',
            id: 'latest',
            category: LoggerCategory.approval,
            actorUid: actorUid,
            shopId: shopId,
            status: status,
            summary: status == 'approved'
                ? 'Menyetujui toko'
                : 'Keputusan approval ($status)',
            note: SafeParse.asString(latest['note']),
            timestampMs:
                SafeParse.asTimestampMs(
                  latest['approvedAt'] ?? latest['verifiedAt'],
                ) ??
                0,
          );
        }
      }
    });

    // Fallback approval & banned dari node shopId/$shopId
    shopsRoot.forEach((shopId, raw) {
      final shopMap = SafeParse.asStringMap(raw);
      final verifiedBy = SafeParse.asString(shopMap['verifiedBy']);
      final status = SafeParse.asString(
        shopMap['status'],
        fallback: shopMap['verified'] == true ? 'approved' : 'pending',
      ).toLowerCase();

      if (verifiedBy.isNotEmpty &&
          !entries.any(
            (e) => e.category == LoggerCategory.approval && e.shopId == shopId,
          )) {
        addEntry(
          uniqueKey: 'apr::$shopId::shop_fallback',
          id: 'shop_verified',
          category: LoggerCategory.approval,
          actorUid: verifiedBy,
          shopId: shopId,
          status: status,
          summary: shopMap['verified'] == true
              ? 'Menyetujui toko'
              : 'Status approval ($status)',
          note: SafeParse.asString(shopMap['approvalNote']),
          timestampMs: SafeParse.asTimestampMs(shopMap['verifiedAt']) ?? 0,
        );
      }

      if (status == 'banned') {
        final bannedBy = SafeParse.asString(
          shopMap['bannedByUid'],
          fallback: verifiedBy,
        );
        addEntry(
          uniqueKey: 'vio::$shopId::shop_banned',
          id: 'shop_banned',
          category: LoggerCategory.violation,
          actorUid: bannedBy,
          shopId: shopId,
          status: 'banned',
          summary: 'Menindak Banned seller',
          note: SafeParse.asString(shopMap['banReason']),
          timestampMs:
              SafeParse.asTimestampMs(
                shopMap['bannedAt'] ?? shopMap['updatedAt'],
              ) ??
              0,
        );
      }
    });

    // 2. Interaksi PELANGGARAN (Divisi 8)
    violationsRoot.forEach((violationId, raw) {
      final map = SafeParse.asStringMap(raw);
      if (map.isEmpty) return;
      final shopId = SafeParse.asString(map['shopId'], fallback: violationId);
      final status = SafeParse.asString(
        map['status'],
        fallback: 'pending',
      ).toLowerCase();
      final actorUid = SafeParse.asString(
        map['bannedByUid'] ??
            map['handledByUid'] ??
            map['actionByUid'] ??
            map['reportedByUid'],
      );
      final title = SafeParse.asString(
        map['title'],
        fallback: status == 'banned'
            ? 'Menindak Banned seller'
            : 'Pelanggaran toko ($status)',
      );
      addEntry(
        uniqueKey: 'vio::$violationId',
        id: violationId,
        category: LoggerCategory.violation,
        actorUid: actorUid,
        shopId: shopId,
        status: status,
        summary: title,
        note: SafeParse.asString(
          map['banReason'] ?? map['description'] ?? map['note'],
        ),
        timestampMs:
            SafeParse.asTimestampMs(
              map['bannedAt'] ?? map['updatedAt'] ?? map['createdAt'],
            ) ??
            0,
        isUnhandled: status == 'pending' || status == 'open',
      );
    });

    // 3. Komplain Seller yang TIDAK DITINDAK (Divisi 7)
    void parseComplaintMap(String key, dynamic raw, {String? fallbackShopId}) {
      final map = SafeParse.asStringMap(raw);
      if (map.isEmpty) return;
      final status = SafeParse.asString(
        map['status'],
        fallback: 'pending',
      ).toLowerCase();
      final isResolved =
          _resolvedComplaintStatuses.contains(status) || map['handled'] == true;
      if (isResolved) return;

      final shopId = SafeParse.asString(
        map['shopId'],
        fallback: fallbackShopId ?? '',
      );
      final shopMap = shopId.isNotEmpty
          ? SafeParse.asStringMap(shopsRoot[shopId])
          : const <String, dynamic>{};

      final actorUid = SafeParse.asString(
        map['assignedToUid'] ??
            map['handlerUid'] ??
            map['sellerUid'] ??
            map['ownerUid'] ??
            shopMap['ownerId'] ??
            shopMap['ownerUid'],
      );
      final title = SafeParse.asString(
        map['title'] ?? map['subject'] ?? map['reason'],
        fallback: 'Komplain seller belum ditindak',
      );
      addEntry(
        uniqueKey: 'cmp::${shopId.isEmpty ? 'all' : shopId}::$key',
        id: key,
        category: LoggerCategory.unhandledComplaint,
        actorUid: actorUid,
        shopId: shopId.isEmpty ? null : shopId,
        status: status,
        summary: title,
        note: SafeParse.asString(
          map['message'] ?? map['description'] ?? map['note'],
        ),
        timestampMs:
            SafeParse.asTimestampMs(
              map['createdAt'] ?? map['updatedAt'] ?? map['timestamp'],
            ) ??
            0,
        isUnhandled: true,
      );
    }

    shopComplaintsRoot.forEach((shopId, groupRaw) {
      final groupMap = SafeParse.asStringMap(groupRaw);
      if (groupMap.isEmpty) return;
      if (groupMap.containsKey('status') ||
          groupMap.containsKey('title') ||
          groupMap.containsKey('message')) {
        parseComplaintMap(shopId, groupMap, fallbackShopId: shopId);
      } else {
        groupMap.forEach((complaintId, entryRaw) {
          parseComplaintMap(complaintId, entryRaw, fallbackShopId: shopId);
        });
      }
    });

    genericComplaintsRoot.forEach((key, raw) {
      if (key == 'shops') return;
      parseComplaintMap(key, raw);
    });

    // 4. Verifikasi Top Up Saldo (Divisi Keuangan 10/11)
    cashflowRoot.forEach((txId, raw) {
      final map = SafeParse.asStringMap(raw);
      if (map.isEmpty) return;
      final type = SafeParse.asString(map['type']).toLowerCase();
      if (!type.contains('topup')) return;
      final status = SafeParse.asString(
        map['status'],
        fallback: 'approved',
      ).toLowerCase();
      final actorUid = SafeParse.asString(map['processedByUid']);
      final targetUid = SafeParse.asString(map['uid']);
      final targetName = SafeParse.asString(
        map['userName'],
        fallback: resolveUser(targetUid).name,
      );
      final nominal = SafeParse.asNum(map['nominal'] ?? map['amount']);
      final method = SafeParse.asString(map['methodLabel']);
      final verb = status == 'rejected' ? 'Menolak top up' : 'Menyetujui top up';

      addEntry(
        uniqueKey: 'topup::$txId',
        id: txId,
        category: LoggerCategory.topup,
        actorUid: actorUid,
        shopId: null,
        status: status,
        summary:
            '$verb $targetName • ${CurrencyFormatter.formatRupiah(nominal)}',
        note: [
          if (method.isNotEmpty) method,
          if (SafeParse.asString(map['note']).isNotEmpty)
            SafeParse.asString(map['note']),
        ].join(' • '),
        timestampMs: SafeParse.asTimestampMs(map['createdAt']) ?? 0,
      );
    });

    return _buildResult(entries);
  }
}
