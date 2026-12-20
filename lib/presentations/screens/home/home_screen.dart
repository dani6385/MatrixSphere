import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';
import 'package:matrix_sphere/presentations/helpers/crash_free_calculator.dart';
import 'package:shared_services/shared_services.dart';

import 'widgets/home_appbar.dart';
import 'widgets/home_body.dart';
import 'widgets/home_end_drawer.dart';
import 'widgets/home_main_drawer.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final UnifiedService _unifiedService = UnifiedService.instance;

  final String _selectedCategory = 'Semua';
  final bool _showMetricsSummary = true;
  CrashFreeMetrics? _crashFreeMetrics;

  final List<HomeQuickStatItem> _quickStats = const [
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

  final List<String> _recentActivities = const [
    '2 pengajuan approval menunggu tinjauan di System',
    'Grafik pendapatan harian diperbarui pada modul Summary',
    'Pemantauan log & crashlytics aktif di Monitor',
  ];

  @override
  void initState() {
    super.initState();
    unawaited(_loadData());
  }

  Future<void> _loadData({bool logRefreshEvent = false}) async {
    await _loadCrashFreeMetrics();

    if (logRefreshEvent) {
      unawaited(
        _unifiedService
            .logEvent(
              appKey: MatrixAppSource.matrixSphere.key,
              appLabel: MatrixAppSource.matrixSphere.label,
              eventName: 'home_refresh',
              params: <String, Object?>{'category': _selectedCategory},
            )
            .catchError((_) {}),
      );
    }
  }

  Future<void> _refreshData() => _loadData(logRefreshEvent: true);
  Future<void> _handlePullToRefresh() async {
    await _refreshData();
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Ringkasan Home diperbarui')));
  }

  Future<void> _loadCrashFreeMetrics() async {
    try {
      final sinceMs = DateTime.now()
          .subtract(const Duration(days: 7))
          .millisecondsSinceEpoch;

      final analyticsMap = await rtdbService.getMap(
        'telemetry/analytics/matrix_sphere',
      );
      final crashesMap = await rtdbService.getMap(
        'telemetry/crashes/matrix_sphere',
      );

      final metrics = CrashFreeMetrics.fromTelemetryMaps(
        analyticsMap: analyticsMap,
        crashesMap: crashesMap,
        sinceTimestampMs: sinceMs,
      );

      if (!mounted) return;
      setState(() => _crashFreeMetrics = metrics);
    } catch (_) {
      // Biarkan fallback null / nilai sebelumnya jika gagal membaca telemetri.
    }
  }

  void _openPage(Widget page) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

  void _showCrashFreeDetails() {
    final metrics = _crashFreeMetrics;
    if (metrics == null || !mounted) return;

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Ringkasan Crash-Free (7 Hari)',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                Text('Persentase: ${metrics.formatted}'),
                Text('Total Sesi/Event: ${metrics.totalSessions}'),
                Text('Sesi/Crash Fatal: ${metrics.crashedSessions}'),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () {
                      Navigator.of(context).pop();
                      // Arahkan ke rute monitor/telemetry jika tersedia, misal:
                      // context.go('/monitor'); atau AppNavigation.pushToMonitor(context);
                    },
                    icon: const Icon(Icons.monitor_heart_outlined),
                    label: const Text('Buka Monitor Telemetri'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _handleDrawerNav(HomeNavSection section) {
    switch (section) {
      case HomeNavSection.home:
        break;
      case HomeNavSection.systems:
        _openPage(AppNavigation.pushToSystem(context) as Widget);
        break;
      case HomeNavSection.analytics:
        _openPage(AppNavigation.pushToAnalytics(context) as Widget);
        break;
      case HomeNavSection.transactions:
        _openPage(AppNavigation.pushToMonitor(context) as Widget);
        break;
      case HomeNavSection.attendance:
        _openPage(AppNavigation.pushToAttendance(context) as Widget);
        break;
      case HomeNavSection.messages:
        _openPage(AppNavigation.pushToMessages(context) as Widget);
        break;
      case HomeNavSection.notifications:
        _openPage(AppNavigation.pushToNotification(context) as Widget);
        break;
      case HomeNavSection.profile:
        _openPage(AppNavigation.pushToUserProfile(context) as Widget);
        break;
      case HomeNavSection.companyProfile:
        _openPage(AppNavigation.pushToCompanyProfile(context) as Widget);
        throw UnimplementedError();
      case HomeNavSection.workList:
        _openPage(AppNavigation.pushToUserManagement(context) as Widget);
        throw UnimplementedError();
    }
  }

  List<HomeModuleCardItem> get _allModules => [
    HomeModuleCardItem(
      id: 'attendance',
      title: 'Attendance',
      subtitle: 'Check-in, check-out & rekap kehadiran',
      category: 'Operasional',
      icon: Icons.fingerprint,
      color: Colors.green,
      onTap: () => _openPage(AppNavigation.pushToAttendance(context) as Widget),
    ),
    HomeModuleCardItem(
      id: 'monitor',
      title: 'Monitor',
      subtitle: 'Analytics, crashlytics & log sistem',
      category: 'Operasional',
      icon: Icons.monitor,
      color: Colors.blue,
      onTap: () => _openPage(AppNavigation.pushToMonitor(context) as Widget),
    ),
    HomeModuleCardItem(
      id: 'summary',
      title: 'Summary',
      subtitle: 'Grafik pendapatan jam, hari, bulan & tahun',
      category: 'Operasional',
      icon: Icons.bar_chart,
      color: Colors.indigo,
      onTap: () => _openPage(AppNavigation.pushToAnalytics(context) as Widget),
    ),
    HomeModuleCardItem(
      id: 'system',
      title: 'System',
      subtitle: 'Approval, pelanggaran, komplain & user',
      category: 'Ekosistem',
      icon: Icons.admin_panel_settings,
      color: Colors.deepOrange,
      badgeCount: '2',
      onTap: () => _openPage(AppNavigation.pushToSystem(context) as Widget),
    ),
    HomeModuleCardItem(
      id: 'messages',
      title: 'Messages',
      subtitle: 'Komunikasi internal & koordinasi tim',
      category: 'Ekosistem',
      icon: Icons.chat_bubble_outline,
      color: Colors.teal,
      onTap: () => _openPage(AppNavigation.pushToMessages(context) as Widget),
    ),
    HomeModuleCardItem(
      id: 'notifications',
      title: 'Notifications',
      subtitle: 'Notifikasi sistem & pembaruan status',
      category: 'Ekosistem',
      icon: Icons.notifications_none,
      color: Colors.purple,
      onTap: () =>
          _openPage(AppNavigation.pushToNotification(context) as Widget),
    ),
  ];

  List<HomeModuleCardItem> get _filteredModules {
    if (_selectedCategory == 'Semua') return _allModules;
    return _allModules.where((m) => m.category == _selectedCategory).toList();
  }

  Future<void> _handleLogout() async {
    try {
      await FirebaseAuth.instance.signOut();
    } catch (e, st) {
      unawaited(
        _unifiedService.recordCrash(
          app: MatrixAppSource.matrixSphere,
          error: e,
          stackTrace: st,
          reason: 'Gagal logout dari HomeScreen',
          fatal: false,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: HomeAppBar(),
      drawerEnableOpenDragGesture: false,
      endDrawerEnableOpenDragGesture: false,
      drawer: HomeMainDrawer(
        activeSection: HomeNavSection.home,
        onSelectSection: _handleDrawerNav,
        onLogout: _handleLogout,
      ),
      endDrawer: HomeEndDrawer(),
      body: HomeBody(
        showMetricsSummary: _showMetricsSummary,
        selectedCategory: _selectedCategory,
        quickStats: _quickStats,
        crashFreeMetrics: _crashFreeMetrics,
        onCrashFreeTap: _crashFreeMetrics == null
            ? null
            : _showCrashFreeDetails,
        modules: _filteredModules,
        recentActivities: _recentActivities,
        onRefresh: _handlePullToRefresh,
      ),
    );
  }
}
