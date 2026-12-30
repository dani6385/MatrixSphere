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
      value: '2',
      icon: Icons.pending_actions,
    ),
    HomeQuickStatItem(
      label: 'Crash-Free',
      value: '99.4%',
      icon: Icons.health_and_safety_outlined,
    ),
  ];

  static const List<String> recentActivities = <String>[
    '2 pengajuan approval menunggu tinjauan di System',
    'Grafik pendapatan harian diperbarui pada modul Summary',
    'Pemantauan log & crashlytics aktif di Monitor',
  ];

  static List<HomeModuleCardItem> modules(BuildContext context) {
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
        badgeCount: '2',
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
    String selectedCategory,
  ) {
    final items = modules(context);
    if (selectedCategory == defaultCategory) return items;
    return items.where((item) => item.category == selectedCategory).toList();
  }
}
