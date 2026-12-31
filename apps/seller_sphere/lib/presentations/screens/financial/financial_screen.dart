import 'package:flutter/material.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';
import 'package:shared_core/shared_core.dart';

import 'widgets/financial_appbar.dart';
import 'widgets/financial_body.dart';
import 'widgets/financial_data.dart';
import 'widgets/financial_end_drawer.dart';
import 'widgets/financial_main_drawer.dart';

class FinancialScreen extends StatefulWidget {
  const FinancialScreen({super.key});

  @override
  State<FinancialScreen> createState() => _FinancialScreenState();
}

class _FinancialScreenState extends State<FinancialScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final TextEditingController _searchController = TextEditingController();
  late final SyncController _syncController;

  @override
  void initState() {
    super.initState();
    _syncController = SyncController();
    _syncController.addListener(_onSyncChanged);
  }

  FinancialGranularity _granularity = FinancialGranularity.monthly;
  bool _isSearching = false;
  bool _isSyncing = false;
  String _searchQuery = '';

  static const _company = FinancialCompanyDrawer(
    name: 'Matrix Sphere',
    subtitle: 'Cashflow, Payroll & Operasional',
    bannerUrl:
        'https://images.unsplash.com/photo-1486406146926-c627a92ad1ab?w=1200',
    photoUrl: 'https://images.unsplash.com/photo-1558494949-ef010cbdcc31?w=400',
  );

  static const _user = FinancialUserDrawer(
    name: 'Dani Nurjaman',
    roleLabel: 'Teknisi Pengairan & Kelistrikan',
    email: 'dani@matrixsphere.local',
    bannerUrl:
        'https://images.unsplash.com/photo-1451187580459-43490279c0fa?w=1200',
    photoUrl:
        'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?w=400',
    isOnline: true,
  );

  static const List<FinancialPeriodPoint> _monthlyPoints = [
    FinancialPeriodPoint(
      label: 'Agt',
      revenue: 148000000,
      salaryExpense: 52000000,
      operationalExpense: 24000000,
      infrastructureExpense: 15000000,
      taxAndOtherExpense: 9000000,
    ),
    FinancialPeriodPoint(
      label: 'Sep',
      revenue: 162000000,
      salaryExpense: 54000000,
      operationalExpense: 26000000,
      infrastructureExpense: 18000000,
      taxAndOtherExpense: 10000000,
    ),
    FinancialPeriodPoint(
      label: 'Okt',
      revenue: 175000000,
      salaryExpense: 55000000,
      operationalExpense: 29000000,
      infrastructureExpense: 21000000,
      taxAndOtherExpense: 11000000,
    ),
    FinancialPeriodPoint(
      label: 'Nov',
      revenue: 191000000,
      salaryExpense: 57000000,
      operationalExpense: 31000000,
      infrastructureExpense: 24000000,
      taxAndOtherExpense: 12500000,
    ),
    FinancialPeriodPoint(
      label: 'Des',
      revenue: 210000000,
      salaryExpense: 60000000,
      operationalExpense: 33000000,
      infrastructureExpense: 22000000,
      taxAndOtherExpense: 14000000,
    ),
  ];

  static const List<FinancialPeriodPoint> _yearlyPoints = [
    FinancialPeriodPoint(
      label: '2024',
      revenue: 1420000000,
      salaryExpense: 510000000,
      operationalExpense: 245000000,
      infrastructureExpense: 160000000,
      taxAndOtherExpense: 95000000,
    ),
    FinancialPeriodPoint(
      label: '2025',
      revenue: 1780000000,
      salaryExpense: 590000000,
      operationalExpense: 290000000,
      infrastructureExpense: 210000000,
      taxAndOtherExpense: 118000000,
    ),
    FinancialPeriodPoint(
      label: '2026',
      revenue: 2140000000,
      salaryExpense: 660000000,
      operationalExpense: 335000000,
      infrastructureExpense: 248000000,
      taxAndOtherExpense: 142000000,
    ),
  ];

  @override
  void dispose() {
    _syncController.removeListener(_onSyncChanged);
    _syncController
        .dispose(); // hanya jika screen ini yang membuat instance-nya
    _searchController.dispose();
    super.dispose();
  }

  void _onSyncChanged() {
    if (!mounted) return;
    setState(() => _isSyncing = _syncController.isSyncing);
  }

  List<FinancialPeriodPoint> get _activePoints =>
      _granularity == FinancialGranularity.monthly
      ? _monthlyPoints
      : _yearlyPoints;

  void _toggleSearch() {
    setState(() {
      if (_isSearching) {
        _searchController.clear();
        _searchQuery = '';
      }
      _isSearching = !_isSearching;
    });
  }

  Future<void> _refreshFinancialData() async {
    if (_isSyncing) return;
    setState(() => _isSyncing = true);
    try {
      /*await unifiedService.syncFinancial(
        nodes: const ['matrix_cashflow', 'matrix_payroll'],
      );*/
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Akses matrix_cashflow ditolak atau koneksi gagal.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSyncing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      appBar: FinancialAppBar(
        granularity: _granularity,
        isSearching: _isSearching,
        isSyncing: _isSyncing,
        searchController: _searchController,
        onSearchChanged: (value) => setState(() => _searchQuery = value),
        onToggleSearch: _toggleSearch,
        onGranularityChanged: (next) => setState(() => _granularity = next),
        onRefresh: _refreshFinancialData,
        onOpenEndDrawer: () => _scaffoldKey.currentState?.openEndDrawer(),
      ),
      drawer: FinancialMainDrawer(
        company: _company,
        granularity: _granularity,
        onSelectGranularity: (next) => setState(() => _granularity = next),
        onNavigateHome: () => AppNavigation.goToHome(context),
        onNavigateManagement: () => AppNavigation.pushToManagement(context),
        onNavigateAttendanceHistory: () => AppNavigation.pushToAttendanceHistory(context),
        onNavigateStreaming: () => AppNavigation.pushToLiveStreaming(context),
        onNavigateNotifications: () => AppNavigation.pushToNotification(context),
        onNavigateSettings: () => AppNavigation.pushToSettings(context),
      ),
      endDrawer: FinancialEndDrawer(
        user: _user,
        onOpenProfile: () => AppNavigation.pushToUserProfile(context),
        onOpenCompanyProfile: () => AppNavigation.pushToCompanyProfile(context),
        onOpenSettings: () => AppNavigation.pushToSettings(context),
        onLogout: () {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Sesi keluar belum terhubung')),
          );
        },
      ),
      body: FinancialBody(
        points: _activePoints,
        searchQuery: _searchQuery,
        onRefresh: _refreshFinancialData,
      ),
    );
  }
}
