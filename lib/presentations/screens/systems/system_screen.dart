import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import 'data/system_data.dart';
import 'widgets/system_appbar.dart';
import 'widgets/system_body.dart';
import 'widgets/system_end_drawer.dart';
import 'widgets/system_main_drawer.dart';

class SystemScreen extends StatefulWidget {
  final Widget? bottomNavigationBar;

  const SystemScreen({super.key, this.bottomNavigationBar});

  @override
  State<SystemScreen> createState() => _SystemScreenState();
}

class _SystemScreenState extends State<SystemScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final TextEditingController _searchController = TextEditingController();

  bool _isSearching = false;
  bool _isSyncing = false;
  String _searchQuery = '';
  late List<SellerWatchRecord> _records;

  @override
  void initState() {
    super.initState();
    _records = SystemSeed.sellerWatchlist();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _syncRecords() async {
    if (_isSyncing) return;
    setState(() => _isSyncing = true);
    try {
      await Future<void>.delayed(const Duration(milliseconds: 500));
    } finally {
      if (mounted) setState(() => _isSyncing = false);
    }
  }

  void _updateStatus(
    SellerWatchRecord record,
    SellerActionStatus nextStatus,
  ) {
    final nextRisk = nextStatus == SellerActionStatus.suspended
        ? SellerRiskLevel.critical
        : record.riskLevel;

    setState(() {
      _records = _records
          .map(
            (r) => r.id == record.id
                ? r.copyWith(
                    actionStatus: nextStatus,
                    riskLevel: nextRisk,
                    updatedAt: DateTime.now(),
                  )
                : r,
          )
          .toList();
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '${record.storeName}: status diperbarui ke ${nextStatus.name}.',
        ),
      ),
    );
  }

  Future<void> _copyAuditSummary() async {
    final lines = _records
        .map(
          (r) =>
              '${r.storeName} | skor ${r.riskScore} | rating ${r.currentRating} (prev ${r.previousRating}) | komplain ${r.unhandledComplaints} | ${r.actionStatus.name}',
        )
        .join('\n');
    await Clipboard.setData(ClipboardData(text: lines));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Ringkasan audit seller disalin.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final criticalCount =
        _records.where((r) => r.riskLevel == SellerRiskLevel.critical).length;
    final overdueComplaints =
        _records.where((r) => r.oldestComplaintHours > 24).length;
    final suspendedSellers = _records
        .where((r) => r.actionStatus == SellerActionStatus.suspended)
        .length;

    return Scaffold(
      key: _scaffoldKey,
      extendBody: widget.bottomNavigationBar != null,
      appBar: SystemAppBar(
        criticalCount: criticalCount,
        isSearching: _isSearching,
        isSyncing: _isSyncing,
        searchController: _searchController,
        onSearchChanged: (v) => setState(() => _searchQuery = v),
        onToggleSearch: () {
          setState(() {
            if (_isSearching) {
              _searchController.clear();
              _searchQuery = '';
            }
            _isSearching = !_isSearching;
          });
        },
        onRefresh: _syncRecords,
        onOpenMainDrawer: () => _scaffoldKey.currentState?.openDrawer(),
        onOpenEndDrawer: () => _scaffoldKey.currentState?.openEndDrawer(),
      ),
      drawer: SystemMainDrawer(
        onNavigateHome: () => context.go('/'),
        onNavigateMonitor: () => context.push('/monitors'),
        onNavigateTransaction: () => context.push('/transaction'),
        onNavigateFinancial: () => context.push('/financial'),
        onNavigateStreaming: () => context.push('/streaming'),
        onNavigateSimulation: () => context.push('/simulation'),
      ),
      endDrawer: SystemEndDrawer(
        overdueComplaints: overdueComplaints,
        suspendedSellers: suspendedSellers,
        onSyncNow: _syncRecords,
        onExportSummary: _copyAuditSummary,
        onResetSeed: () => setState(() => _records = SystemSeed.sellerWatchlist()),
      ),
      body: SystemBody(
        records: _records,
        searchQuery: _searchQuery,
        onUpdateStatus: _updateStatus,
        onRefresh: _syncRecords,
      ),
      bottomNavigationBar: widget.bottomNavigationBar,
    );
  }
}
