import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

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

  late List<MonitorTelemetryItem> _crashes;
  late List<MonitorTelemetryItem> _logs;
  late List<MonitorAnalyticsItem> _analytics;

  @override
  void initState() {
    super.initState();
    _loadSeedData();
  }

  void _loadSeedData() {
    _crashes = MonitorSeed.crashes();
    _logs = MonitorSeed.logs();
    _analytics = MonitorSeed.analytics();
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
      await Future<void>.delayed(const Duration(milliseconds: 450));
      if (!mounted) return;
      setState(_loadSeedData);
    } finally {
      if (mounted) {
        setState(() => _isRefreshing = false);
      }
    }
  }

  void _deleteTelemetry(MonitorTelemetryItem target) {
    setState(() {
      _crashes = _crashes.where((item) => item.id != target.id).toList();
      _logs = _logs.where((item) => item.id != target.id).toList();
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Item ${target.id} dihapus (mock).')),
    );
  }

  void _clearCurrentMode() {
    setState(() {
      if (_selectedAppKey == 'all') {
        _crashes = const [];
        _logs = const [];
      } else {
        _crashes = _crashes
            .where((item) => item.appKey != _selectedAppKey)
            .toList();
        _logs = _logs.where((item) => item.appKey != _selectedAppKey).toList();
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Data telemetri mock dibersihkan.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    const company = MonitorSeed.companyDrawer;
    const user = MonitorSeed.userDrawer;

    return Scaffold(
      key: _scaffoldKey,
      extendBody: widget.bottomNavigationBar != null,
      appBar: MonitorAppBar(
        isSearching: _isSearching,
        isRefreshing: _isRefreshing,
        totalFilteredCount: _activeCount,
        searchController: _searchController,
        onSearchChanged: (value) => setState(() => _searchQuery = value),
        onToggleSearch: _toggleSearch,
        onRefresh: _refreshMonitorData,
        onOpenEndDrawer: () => _scaffoldKey.currentState?.openEndDrawer(),
      ),
      drawer: MonitorMainDrawer(
        company: company,
        selectedAppKey: _selectedAppKey,
        onSelectAppKey: (key) => setState(() => _selectedAppKey = key),
        onNavigateHome: () => context.go('/'),
        onNavigateStreaming: () => context.push('/streaming'),
        onNavigateFinancial: () => context.push('/financial'),
        onNavigateTransaction: () => context.push('/transaction'),
        onNavigateSimulation: () => context.push('/simulation'),
        onNavigateSettings: () => context.push('/settings'),
      ),
      endDrawer: MonitorEndDrawer(
        user: user,
        crashCount: _crashes.length,
        logCount: _logs.length,
        analyticsCount: _analytics.length,
        onResetSeedData: () {
          setState(_loadSeedData);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Data hardcoded dipulihkan.')),
          );
        },
        onOpenProfile: () => context.push('/profile'),
        onOpenSettings: () => context.push('/settings'),
      ),
      body: Padding(
        padding: EdgeInsets.only(
          bottom: widget.bottomNavigationBar != null ? 84 : 0,
        ),
        child: MonitorBody(
          crashes: _crashes,
          logs: _logs,
          analytics: _analytics,
          selectedAppKey: _selectedAppKey,
          searchQuery: _searchQuery,
          canDeleteTelemetry: user.canDeleteTelemetry,
          onSelectAppKey: (key) => setState(() => _selectedAppKey = key),
          onDeleteTelemetry: _deleteTelemetry,
          onClearCurrentMode: _clearCurrentMode,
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
  }
}
