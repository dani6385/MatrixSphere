import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';
import 'package:matrix_sphere/navigations/app_routes.dart';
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

  String _selectedCategory = 'Semua';
  bool _showMetricsSummary = true;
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

  static const List<String> _weekLabels = [
    'Sen',
    'Sel',
    'Rab',
    'Kam',
    'Jum',
    'Sab',
    'Min',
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

  void _openNavAction(Future<void> Function() action) {
    unawaited(action());
  }

  void _showCrashFreeDetails() {
    final metrics = _crashFreeMetrics;
    if (metrics == null || !mounted) return;

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Ringkasan Crash-Free (7 Hari)',
                  style: Theme.of(sheetContext).textTheme.titleMedium?.copyWith(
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
                      Navigator.of(sheetContext).pop();
                      _openNavAction(
                        () => AppNavigation.pushToMonitor(context),
                      );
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

  void _goToBranch(int index, String fallbackRoute) {
    final shell = StatefulNavigationShell.maybeOf(context);
    if (shell != null) {
      shell.goBranch(index, initialLocation: index == shell.currentIndex);
      return;
    }
    context.go(fallbackRoute);
  }

  void _handleDrawerNav(HomeNavSection section) {
    switch (section) {
      case HomeNavSection.home:
        _goToBranch(0, AppRoutes.home);
        break;
      case HomeNavSection.systems:
        _goToBranch(1, AppRoutes.system);
        break;
      case HomeNavSection.analytics:
        _goToBranch(2, AppRoutes.analytics);
        break;
      case HomeNavSection.transactions:
        _goToBranch(3, AppRoutes.monitor);
        break;
      case HomeNavSection.attendance:
        _goToBranch(4, AppRoutes.attendance);
        break;
      case HomeNavSection.chating:
        _openNavAction(() => AppNavigation.pushTochating(context));
        break;
      case HomeNavSection.notifications:
        _openNavAction(() => AppNavigation.pushToNotification(context));
        break;
      case HomeNavSection.profile:
        _openNavAction(() => AppNavigation.pushToUserProfile(context));
        break;
      case HomeNavSection.companyProfile:
        _openNavAction(() => AppNavigation.pushToCompanyProfile(context));
        break;
      case HomeNavSection.workList:
        _openNavAction(() => AppNavigation.pushToManagementUser(context));
        break;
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
      usageByDay: const [12, 15, 14, 19, 22, 9, 6],
      dayLabels: _weekLabels,
      onTap: () =>
          _openNavAction(() => AppNavigation.pushToAttendance(context)),
    ),
    HomeModuleCardItem(
      id: 'monitor',
      title: 'Monitor',
      subtitle: 'Analytics, crashlytics & log sistem',
      category: 'Operasional',
      icon: Icons.monitor_heart_rounded,
      color: Colors.blue,
      badgeCount: 'Live',
      usageByDay: const [18, 24, 21, 35, 42, 30, 38],
      dayLabels: _weekLabels,
      onTap: () => _openNavAction(() => AppNavigation.pushToMonitor(context)),
    ),
    HomeModuleCardItem(
      id: 'summary',
      title: 'Summary',
      subtitle: 'Grafik pendapatan jam, hari, bulan & tahun',
      category: 'Operasional',
      icon: Icons.bar_chart,
      color: Colors.indigo,
      usageByDay: const [28, 31, 27, 36, 44, 49, 41],
      dayLabels: _weekLabels,
      onTap: () => _openNavAction(() => AppNavigation.pushToAnalytics(context)),
    ),
    HomeModuleCardItem(
      id: 'system',
      title: 'System',
      subtitle: 'Approval, pelanggaran, komplain & user',
      category: 'Ekosistem',
      icon: Icons.admin_panel_settings,
      color: Colors.deepOrange,
      badgeCount: '2',
      usageByDay: const [6, 9, 8, 12, 11, 5, 7],
      dayLabels: _weekLabels,
      onTap: () => _openNavAction(() => AppNavigation.pushToSystem(context)),
    ),
    HomeModuleCardItem(
      id: 'chating',
      title: 'Chating',
      subtitle: 'Komunikasi internal & koordinasi tim',
      category: 'Ekosistem',
      icon: Icons.chat_bubble_outline,
      color: Colors.teal,
      usageByDay: const [34, 40, 38, 46, 52, 29, 31],
      dayLabels: _weekLabels,
      onTap: () => _openNavAction(() => AppNavigation.pushTochating(context)),
    ),
    HomeModuleCardItem(
      id: 'notifications',
      title: 'Notifications',
      subtitle: 'Notifikasi sistem & pembaruan status',
      category: 'Ekosistem',
      icon: Icons.notifications_none,
      color: Colors.purple,
      usageByDay: const [16, 18, 22, 20, 25, 14, 15],
      dayLabels: _weekLabels,
      onTap: () =>
          _openNavAction(() => AppNavigation.pushToNotification(context)),
    ),
  ];

  List<HomeModuleCardItem> get _filteredModules {
    if (_selectedCategory == 'Semua') return _allModules;
    return _allModules.where((m) => m.category == _selectedCategory).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const HomeAppBar(),
      drawerEnableOpenDragGesture: false,
      endDrawerEnableOpenDragGesture: false,
      drawer: HomeMainDrawer(
        activeSection: HomeNavSection.home,
        onSelectSection: _handleDrawerNav,
      ),
      endDrawer: HomeEndDrawer(
        initialCategory: _selectedCategory,
        initialShowMetrics: _showMetricsSummary,
        onApplyFilter: (result) {
          setState(() {
            _selectedCategory = result.category;
            _showMetricsSummary = result.showMetricsSummary;
          });
        },
      ),
      body: HomeBody(
        showMetricsSummary: _showMetricsSummary,
        selectedCategory: _selectedCategory,
        quickStats: _quickStats,
        crashFreeMetrics: _crashFreeMetrics,
        recentActivities: _recentActivities,
        onRefresh: _handlePullToRefresh,
        onCrashFreeTap: _showCrashFreeDetails,
        modules: _filteredModules,
      ),
    );
  }
}
