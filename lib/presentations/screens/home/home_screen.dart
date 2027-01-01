import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';
import 'package:matrix_sphere/presentations/helpers/crash_free_calculator.dart';
import 'package:shared_services/shared_services.dart';
import 'package:shared_ui/shared_ui.dart';

import 'data/home_data.dart';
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

  final String _selectedCategory = HomeData.defaultCategory;
  final bool _showMetricsSummary = true;
  CrashFreeMetrics? _crashFreeMetrics;
  int? _pendingApprovalCount;

  @override
  void initState() {
    super.initState();
    unawaited(_loadData());
  }

  Future<void> _loadData({bool logRefreshEvent = false}) async {
    await Future.wait<void>([
      _loadCrashFreeMetrics(),
      _loadPendingApprovalCount(),
    ]);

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
    showCenterSnackBar(context, 'Ringkasan Home diperbarui');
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

  Future<void> _loadPendingApprovalCount() async {
    try {
      final results = await Future.wait<Map<String, dynamic>?>([
        rtdbService.getMap('shopId').catchError((_) => null),
        rtdbService.getMap('approvals/shops').catchError((_) => null),
      ]);

      final count = HomeData.countPendingApprovals(
        shopsMap: results[0],
        approvalsMap: results[1],
      );

      if (!mounted) return;
      setState(() => _pendingApprovalCount = count);
    } catch (_) {
      // Biarkan nilai sebelumnya jika pembacaan RTDB gagal.
    }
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
                      AppNavigation.pushToMonitor(context);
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
        onLogout: _handleLogout,
      ),
      endDrawer: HomeEndDrawer(),
      body: HomeBody(
        showMetricsSummary: _showMetricsSummary,
        selectedCategory: _selectedCategory,
        crashFreeMetrics: _crashFreeMetrics,
        pendingApprovalCount: _pendingApprovalCount,
        onCrashFreeTap: _crashFreeMetrics == null
            ? null
            : _showCrashFreeDetails,
        onApprovalTap: () => AppNavigation.pushToSystem(context),
        onRefresh: _handlePullToRefresh,
      ),
    );
  }
}
