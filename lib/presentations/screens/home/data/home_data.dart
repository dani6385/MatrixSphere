// lib/presentations/screens/home/data/home_data.dart
import 'package:flutter/material.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';

import 'package:matrix_sphere/presentations/screens/home/widgets/home_body.dart';

class HomeData {
  HomeData._();

  static const String defaultCategory = 'Semua';

  static const List<String> categories = <String>[
    'Semua',
    'Operasional',
    'Ekosistem',
  ];

  static const List<HomeQuickStatItem> quickStats = <HomeQuickStatItem>[
    HomeQuickStatItem(
      label: 'User Aktif',
      value: '1,357',
      icon: Icons.people_outline,
    ),
    HomeQuickStatItem(
      label: 'Approval',
      value: '-',
      icon: Icons.pending_actions,
    ),
    HomeQuickStatItem(
      label: 'Crash-Free',
      value: '99.4%',
      icon: Icons.health_and_safety_outlined,
    ),
  ];

  static const List<String> recentActivities = <String>[
    'Memeriksa pengajuan approval di System...',
    'Grafik pendapatan harian diperbarui pada modul Summary',
    'Pemantauan log & crashlytics aktif di Monitor',
  ];

  /// Menghitung jumlah pengajuan approval toko berstatus Pending dari RTDB
  /// (`shopId` & `approvals/shops`) menggunakan aturan status yang sama
  /// dengan `SystemBody`.
  static int countPendingApprovals({
    Map<String, dynamic>? shopsMap,
    Map<String, dynamic>? approvalsMap,
  }) {
    final sellerRoot = shopsMap ?? const <String, dynamic>{};
    final approvalsRoot = approvalsMap ?? const <String, dynamic>{};

    final shopIds = <String>{...sellerRoot.keys, ...approvalsRoot.keys}
        .where((k) => k.trim().isNotEmpty);

    const blockedStatuses = <String>{
      'rejected',
      'revoked',
      'suspended',
      'blocked',
      'inactive',
    };
    const approvedStatuses = <String>{'approved', 'verified', 'active'};

    int pendingCount = 0;
    for (final shopId in shopIds) {
      final sellerMap = sellerRoot[shopId] is Map
          ? Map<String, dynamic>.from(sellerRoot[shopId] as Map)
          : null;
      final approvalWrapper = approvalsRoot[shopId] is Map
          ? Map<String, dynamic>.from(approvalsRoot[shopId] as Map)
          : null;
      final latestApproval = approvalWrapper?['latestApproval'] is Map
          ? Map<String, dynamic>.from(
              approvalWrapper!['latestApproval'] as Map,
            )
          : null;

      final latestStatus = _readNonEmptyLower(latestApproval?['status']);
      final sellerStatus = _readNonEmptyLower(sellerMap?['status']);

      final isExplicitPending =
          latestStatus == 'pending' ||
          (latestStatus == null && sellerStatus == 'pending');

      final isRejected =
          (latestStatus != null && blockedStatuses.contains(latestStatus)) ||
          (sellerStatus != null && blockedStatuses.contains(sellerStatus)) ||
          (!isExplicitPending && sellerMap?['active'] == false);

      final isApproved =
          !isRejected &&
          ((latestStatus != null && approvedStatuses.contains(latestStatus)) ||
              latestApproval?['approved'] == true ||
              sellerMap?['verified'] == true);

      if (!isRejected && !isApproved) {
        pendingCount++;
      }
    }

    return pendingCount;
  }

  static String? _readNonEmptyLower(Object? raw) {
    final text = raw?.toString().trim().toLowerCase() ?? '';
    return text.isEmpty ? null : text;
  }

  static List<HomeQuickStatItem> buildQuickStats({int? pendingApprovalCount}) {
    final approvalValue = pendingApprovalCount?.toString() ?? '-';
    return quickStats.map((stat) {
      if (stat.label.toLowerCase() == 'approval') {
        return HomeQuickStatItem(
          label: stat.label,
          value: approvalValue,
          icon: stat.icon,
        );
      }
      return stat;
    }).toList();
  }

  static List<String> buildRecentActivities({int? pendingApprovalCount}) {
    final String approvalActivity;
    if (pendingApprovalCount == null) {
      approvalActivity = 'Memeriksa pengajuan approval di System...';
    } else if (pendingApprovalCount == 0) {
      approvalActivity = 'Tidak ada pengajuan approval yang menunggu di System';
    } else {
      approvalActivity =
          '$pendingApprovalCount pengajuan approval menunggu tinjauan di System';
    }

    return <String>[
      approvalActivity,
      'Grafik pendapatan harian diperbarui pada modul Summary',
      'Pemantauan log & crashlytics aktif di Monitor',
    ];
  }

  static List<HomeModuleCardItem> modules(
    BuildContext context, {
    int? pendingApprovalCount,
  }) {
    final String? systemBadge =
        (pendingApprovalCount != null && pendingApprovalCount > 0)
            ? pendingApprovalCount.toString()
            : null;

    return <HomeModuleCardItem>[
      HomeModuleCardItem(
        id: 'attendance',
        title: 'Attendance',
        subtitle: 'Check-in, check-out & rekap kehadiran',
        category: 'Operasional',
        icon: Icons.fingerprint,
        color: Colors.green,
        onTap: () => AppNavigation.pushToAttendance(context),
      ),
      HomeModuleCardItem(
        id: 'monitor',
        title: 'Monitor',
        subtitle: 'Analytics, crashlytics & log sistem',
        category: 'Operasional',
        icon: Icons.monitor,
        color: Colors.blue,
        onTap: () => AppNavigation.pushToMonitor(context),
      ),
      HomeModuleCardItem(
        id: 'summary',
        title: 'Summary',
        subtitle: 'Grafik pendapatan jam, hari, bulan & tahun',
        category: 'Operasional',
        icon: Icons.bar_chart,
        color: Colors.indigo,
        onTap: () => AppNavigation.pushToAnalytics(context),
      ),
      HomeModuleCardItem(
        id: 'system',
        title: 'System',
        subtitle: 'Approval, pelanggaran, komplain & user',
        category: 'Ekosistem',
        icon: Icons.admin_panel_settings,
        color: Colors.deepOrange,
        badgeCount: systemBadge,
        onTap: () => AppNavigation.pushToSystem(context),
      ),
      HomeModuleCardItem(
        id: 'chating',
        title: 'chating',
        subtitle: 'Komunikasi internal & koordinasi tim',
        category: 'Ekosistem',
        icon: Icons.chat_bubble_outline,
        color: Colors.teal,
        onTap: () => AppNavigation.pushTochating(context),
      ),
      HomeModuleCardItem(
        id: 'notifications',
        title: 'Notifications',
        subtitle: 'Notifikasi sistem & pembaruan status',
        category: 'Ekosistem',
        icon: Icons.notifications_none,
        color: Colors.purple,
        onTap: () => AppNavigation.pushToNotification(context),
      ),
    ];
  }

  static List<HomeModuleCardItem> filteredModules(
    BuildContext context,
    String selectedCategory, {
    int? pendingApprovalCount,
  }) {
    final items = modules(context, pendingApprovalCount: pendingApprovalCount);
    if (selectedCategory == defaultCategory) return items;
    return items.where((item) => item.category == selectedCategory).toList();
  }
}
