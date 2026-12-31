import 'package:flutter/material.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';
import 'package:shared_services/shared_services.dart';

import 'data/monitor_data.dart';
import 'widgets/monitor_appbar.dart';
import 'widgets/monitor_body.dart';
import 'widgets/monitor_end_drawer.dart';
import 'widgets/monitor_main_drawer.dart';

class MonitorScreen extends StatefulWidget {
  final Widget? bottomNavigationBar;

  const MonitorScreen({super.key, this.bottomNavigationBar});

  @override
  State<MonitorScreen> createState() => _MonitorScreenState();
}

class _MonitorScreenState extends State<MonitorScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final TextEditingController _searchController = TextEditingController();

  bool _isSearching = false;
  bool _isRefreshing = false;
  String _selectedAppKey = 'all';
  String _searchQuery = '';
  int _activeCount = 0;

  // Fallback/seed awal sebelum snapshot RTDB pertama tiba
  List<MonitorTelemetryItem> _seedCrashes = const [];
  List<MonitorTelemetryItem> _seedLogs = const [];
  List<MonitorAnalyticsItem> _seedAnalytics = const [];

  @override
  void initState() {
    super.initState();
    _loadSeedData();
  }

  void _loadSeedData() {
    _seedCrashes = MonitorSeed.crashes();
    _seedLogs = MonitorSeed.logs();
    _seedAnalytics = MonitorSeed.analytics();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _toggleSearch() {
    setState(() {
      if (_isSearching) {
        _searchController.clear();
        _searchQuery = '';
      }
      _isSearching = !_isSearching;
    });
  }

  Future<void> _refreshMonitorData() async {
    if (_isRefreshing) return;
    setState(() => _isRefreshing = true);
    try {
      final filterApp = _resolveFilterApp();
      await Future.wait<void>([
        UnifiedService.instance.watchCrashes(filterApp: filterApp, limit: 100).first.then((_) {}),
        UnifiedService.instance.watchLogs(filterApp: filterApp, limit: 100).first.then((_) {}),
      ]);
    } catch (_) {
      if (mounted) setState(_loadSeedData);
    } finally {
      if (mounted) {
        setState(() => _isRefreshing = false);
      }
    }
  }

  MatrixAppSource? _resolveFilterApp() {
    if (_selectedAppKey == 'all') return null;
    return MatrixAppSource.fromKey(_selectedAppKey);
  }

  Future<void> _deleteTelemetry(MonitorTelemetryItem target) async {
    final isLog = target.severity == MonitorSeverity.info;
    try {
      await UnifiedService.instance.deleteRecord(
        appKey: target.appKey,
        recordId: target.id,
        isLog: isLog,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Item ${target.id} dihapus dari RTDB.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menghapus ${target.id}: $e')),
      );
    }
  }

  Future<void> _clearCurrentMode({required bool isLog}) async {
    final filterApp = _resolveFilterApp();
    try {
      await UnifiedService.instance.clearRecords(
        filterApp: filterApp,
        isLog: isLog,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isLog ? 'Log RTDB dibersihkan.' : 'Crash RTDB dibersihkan.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal membersihkan data RTDB: $e')),
      );
    }
  }

  MonitorSeverity _mapSeverity(String level) {
    switch (level.toLowerCase()) {
      case 'fatal':
        return MonitorSeverity.fatal;
      case 'error':
        return MonitorSeverity.error;
      case 'warning':
        return MonitorSeverity.warning;
      default:
        return MonitorSeverity.info;
    }
  }

  MonitorTelemetryItem _telemetryToMonitorItem(TelemetryRecord r) {
    final rawDevice = r.extra['device'];
    final device = rawDevice is Map ? rawDevice : const <dynamic, dynamic>{};

    return MonitorTelemetryItem(
      id: r.id,
      appKey: r.appKey,
      appLabel: r.appLabel,
      severity: _mapSeverity(r.level),
      message: r.message,
      error: r.error,
      stackTrace: r.stackTrace,
      uid: r.uid,
      route: r.route,
      platform: (device['platform'] ?? 'unknown').toString(),
      deviceModel: (device['device_model'] ?? 'unknown').toString(),
      osVersion: (device['os_version'] ?? '-').toString(),
      timestamp: r.timestamp > 0
          ? DateTime.fromMillisecondsSinceEpoch(r.timestamp)
          : DateTime.now(),
    );
  }

  MonitorAnalyticsItem _analyticsToMonitorItem(AnalyticsEventRecord ev) {
    return MonitorAnalyticsItem(
      id: ev.id,
      appKey: ev.appKey,
      appLabel: ev.appLabel,
      eventName: ev.eventName,
      uid: ev.uid,
      route: ev.route,
      platform: ev.platform,
      deviceModel: ev.deviceModel,
      timestamp: ev.dateTime,
    );
  }

  @override
  Widget build(BuildContext context) {
    const company = MonitorSeed.companyDrawer;
    const user = MonitorSeed.userDrawer;
    final filterApp = _resolveFilterApp();

    return StreamBuilder<List<TelemetryRecord>>(
      stream: UnifiedService.instance.watchCrashes(
        filterApp: filterApp,
        limit: 100,
      ),
      builder: (context, crashSnap) {
        final crashes = crashSnap.hasData
            ? crashSnap.data!.map(_telemetryToMonitorItem).toList()
            : _seedCrashes;

        return StreamBuilder<List<TelemetryRecord>>(
          stream: UnifiedService.instance.watchLogs(
            filterApp: filterApp,
            limit: 100,
          ),
          builder: (context, logSnap) {
            final logs = logSnap.hasData
                ? logSnap.data!.map(_telemetryToMonitorItem).toList()
                : _seedLogs;

            return StreamBuilder<List<AnalyticsEventRecord>>(
              stream: UnifiedService.instance.watchAnalyticsEvents(
                appKey: _selectedAppKey,
                limit: 100,
              ),
              builder: (context, analyticsSnap) {
                final analytics = analyticsSnap.hasData
                    ? analyticsSnap.data!.map(_analyticsToMonitorItem).toList()
                    : _seedAnalytics;

                return Scaffold(
                  key: _scaffoldKey,
                  extendBody: widget.bottomNavigationBar != null,
                  appBar: MonitorAppBar(
                    isSearching: _isSearching,
                    isRefreshing: _isRefreshing,
                    totalFilteredCount: _activeCount,
                    searchController: _searchController,
                    onSearchChanged: (value) =>
                        setState(() => _searchQuery = value),
                    onToggleSearch: _toggleSearch,
                    onRefresh: _refreshMonitorData,
                    onOpenEndDrawer: () =>
                        _scaffoldKey.currentState?.openEndDrawer(),
                  ),
                  drawer: MonitorMainDrawer(
                    company: company,
                    selectedAppKey: _selectedAppKey,
                    onSelectAppKey: (key) =>
                        setState(() => _selectedAppKey = key),
                    onNavigateHome: () => AppNavigation.goToHome(context),
                    onNavigateStreaming: () => AppNavigation.pushToLiveStreaming(context),
                    onNavigateFinancial: () => AppNavigation.pushToFinancial(context),
                    onNavigateTransaction: () => AppNavigation.pushToTransaction(context),
                    onNavigateSimulation: () => AppNavigation.pushToSimulation(context),
                    onNavigateSettings: () => AppNavigation.pushToSettings(context),
                  ),
                  endDrawer: MonitorEndDrawer(
                    user: user,
                    crashCount: crashes.length,
                    logCount: logs.length,
                    analyticsCount: analytics.length,
                    onResetSeedData: () {
                      setState(_loadSeedData);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Data seed lokal dipulihkan.'),
                        ),
                      );
                    },
                    onOpenProfile: () => AppNavigation.pushToUserProfile(context),
                    onOpenSettings: () => AppNavigation.pushToSettings(context),
                  ),
                  body: Padding(
                    padding: EdgeInsets.only(
                      bottom: widget.bottomNavigationBar != null ? 84 : 0,
                    ),
                    child: MonitorBody(
                      crashes: crashes,
                      logs: logs,
                      analytics: analytics,
                      selectedAppKey: _selectedAppKey,
                      searchQuery: _searchQuery,
                      canDeleteTelemetry: user.canDeleteTelemetry,
                      onSelectAppKey: (key) =>
                          setState(() => _selectedAppKey = key),
                      onDeleteTelemetry: (item) => _deleteTelemetry(item),
                      onClearCurrentMode: () => _clearCurrentMode(isLog: false),
                      onCountsChanged: (count) {
                        if (_activeCount == count) return;
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          if (mounted) setState(() => _activeCount = count);
                        });
                      },
                    ),
                  ),
                  bottomNavigationBar: widget.bottomNavigationBar,
                );
              },
            );
          },
        );
      },
    );
  }
}
