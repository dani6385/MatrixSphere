import 'dart:async';

import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:matrix_sphere/presentations/features/wallet/topup_verification_screen.dart';
import 'package:shared_core/shared_core.dart';
import 'package:shared_ui/shared_ui.dart';

import 'widgets/summary_appbar.dart';
import 'widgets/summary_body.dart';
import 'widgets/summary_enddrawer.dart';
import 'widgets/summary_main_drawer.dart';

class SummaryScreen extends StatefulWidget {
  const SummaryScreen({super.key});

  @override
  State<SummaryScreen> createState() => _SummaryScreenState();
}

class _SummaryScreenState extends State<SummaryScreen> {
  RevenuePeriod _selectedPeriod = RevenuePeriod.day;
  SummaryChartStyle _chartStyle = SummaryChartStyle.bar;
  StreamSubscription<DatabaseEvent>? _pendingTopupSub;
  int _pendingTopupCount = 0;

  @override
  void initState() {
    super.initState();
    _subscribePendingTopups();
  }

  @override
  void dispose() {
    unawaited(_pendingTopupSub?.cancel());
    super.dispose();
  }

  void _subscribePendingTopups() {
    unawaited(_pendingTopupSub?.cancel());
    _pendingTopupSub = FirebaseDatabase.instance.ref('wallets').onValue.listen(
      (event) {
        final walletsRoot = SafeParse.asStringMap(event.snapshot.value);
        var count = 0;
        for (final walletRaw in walletsRoot.values) {
          final walletMap = SafeParse.asStringMap(walletRaw);
          final requests = SafeParse.asStringMap(walletMap['topup_requests']);
          for (final reqRaw in requests.values) {
            final req = SafeParse.asStringMap(reqRaw);
            final status = SafeParse.asString(req['status']).toLowerCase();
            if (status == 'pending') count++;
          }
        }
        if (!mounted || _pendingTopupCount == count) return;
        setState(() => _pendingTopupCount = count);
      },
      onError: (_) {
        // Non-keuangan tidak punya izin baca root `wallets`; biarkan badge 0.
        if (!mounted || _pendingTopupCount == 0) return;
        setState(() => _pendingTopupCount = 0);
      },
    );
  }

  final Map<RevenuePeriod, List<RevenuePoint>> _revenueData = {
    RevenuePeriod.hour: const [
      RevenuePoint(label: '08:00', amount: 150000),
      RevenuePoint(label: '10:00', amount: 420000),
      RevenuePoint(label: '12:00', amount: 780000),
      RevenuePoint(label: '14:00', amount: 540000),
      RevenuePoint(label: '16:00', amount: 690000),
      RevenuePoint(label: '18:00', amount: 910000),
      RevenuePoint(label: '20:00', amount: 480000),
    ],
    RevenuePeriod.day: const [
      RevenuePoint(label: 'Sen', amount: 2450000),
      RevenuePoint(label: 'Sel', amount: 3100000),
      RevenuePoint(label: 'Rab', amount: 2890000),
      RevenuePoint(label: 'Kam', amount: 3650000),
      RevenuePoint(label: 'Jum', amount: 4200000),
      RevenuePoint(label: 'Sab', amount: 5150000),
      RevenuePoint(label: 'Min', amount: 4680000),
    ],
    RevenuePeriod.month: const [
      RevenuePoint(label: 'Jan', amount: 42000000),
      RevenuePoint(label: 'Feb', amount: 38500000),
      RevenuePoint(label: 'Mar', amount: 47200000),
      RevenuePoint(label: 'Apr', amount: 45800000),
      RevenuePoint(label: 'Mei', amount: 53400000),
      RevenuePoint(label: 'Jun', amount: 58900000),
      RevenuePoint(label: 'Jul', amount: 56200000),
      RevenuePoint(label: 'Agu', amount: 61000000),
      RevenuePoint(label: 'Sep', amount: 59500000),
      RevenuePoint(label: 'Okt', amount: 64300000),
      RevenuePoint(label: 'Nov', amount: 67800000),
      RevenuePoint(label: 'Des', amount: 72500000),
    ],
    RevenuePeriod.year: const [
      RevenuePoint(label: '2022', amount: 420000000),
      RevenuePoint(label: '2023', amount: 535000000),
      RevenuePoint(label: '2024', amount: 648000000),
      RevenuePoint(label: '2025', amount: 712000000),
      RevenuePoint(label: '2026', amount: 765000000),
    ],
  };

  void _handleRefresh() {
    setState(() {});
    showCenterSnackBar(context, 'Grafik pendapatan diperbarui');
  }

  void _handleApplyFilter(SummaryFilterResult result) {
    setState(() {
      _selectedPeriod = result.period;
      _chartStyle = result.chartStyle;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: SummaryAppBar(
        pendingTopupCount: _pendingTopupCount,
        onRefresh: _handleRefresh,
        onOpenTopupVerification: () {
          Navigator.of(context).push<void>(
            MaterialPageRoute<void>(
              builder: (_) => const TopupVerificationScreen(),
            ),
          );
        },
      ),
      drawerEnableOpenDragGesture: false,
      endDrawerEnableOpenDragGesture: false,
      drawer: SummaryMainDrawer(
        selectedPeriod: _selectedPeriod,
        onSelectPeriod: (period) {
          setState(() => _selectedPeriod = period);
        },
        onBackHome: () => Navigator.maybePop(context),
      ),
      endDrawer: SummaryEndDrawer(
        initialPeriod: _selectedPeriod,
        initialChartStyle: _chartStyle,
        onApplyFilter: _handleApplyFilter,
      ),
      body: SummaryBody(
        selectedPeriod: _selectedPeriod,
        chartStyle: _chartStyle,
        dataByPeriod: _revenueData,
        onPeriodChanged: (period) {
          setState(() => _selectedPeriod = period);
        },
      ),
    );
  }
}
