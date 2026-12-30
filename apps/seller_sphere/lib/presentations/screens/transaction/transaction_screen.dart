import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';
import 'package:matrix_sphere/navigations/app_routes.dart';
import 'package:shared_services/shared_services.dart';

import 'widgets/transaction_appbar.dart';
import 'widgets/transaction_body.dart';
import 'data/transaction_data.dart';
import 'widgets/transaction_end_drawer.dart';
import 'widgets/transaction_main_drawer.dart';

class TransactionScreen extends StatefulWidget {
  const TransactionScreen({super.key});

  @override
  State<TransactionScreen> createState() => _TransactionScreenState();
}

class _TransactionScreenState extends State<TransactionScreen> {
  final UnifiedService _unifiedService = UnifiedService.instance;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final TextEditingController _searchController = TextEditingController();

  bool _isSearching = false;
  bool _isSyncing = false;
  String _searchQuery = '';
  TransactionType? _typeFilter;

  static const _company = TransactionCompanyDrawer(
    name: 'Matrix Sphere',
    subtitle: 'Ledger, Orders & Cashflow',
    bannerUrl:
        'https://images.unsplash.com/photo-1486406146926-c627a92ad1ab?w=1200',
    photoUrl:
        'https://images.unsplash.com/photo-1558494949-ef010cbdcc31?w=400',
  );

  static const _user = TransactionUserDrawer(
    name: 'Dani Nurjaman',
    roleLabel: 'Teknisi Pengairan & Kelistrikan',
    email: 'dani@matrixsphere.local',
    bannerUrl:
        'https://images.unsplash.com/photo-1451187580459-43490279c0fa?w=1200',
    photoUrl:
        'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?w=400',
    isOnline: true,
  );

  late List<TransactionItem> _items;

  @override
  void initState() {
    super.initState();
    _unifiedService.setCurrentRoute(AppRoutes.transaction);
    unawaited(
      _unifiedService
          .logScreenView(
            appKey: MatrixAppSource.sellerSphere.key,
            appLabel: MatrixAppSource.sellerSphere.label,
            screenName: 'transaction_screen',
            screenClass: 'TransactionScreen',
          )
          .catchError((_) {}),
    );
    final now = DateTime.now();
    _items = [
      TransactionItem(
        id: 'TRX-001',
        title: 'Pembayaran Tagihan Air Tangki 20.000L',
        referenceCode: 'ORD-9021',
        category: 'Pendapatan Operasional',
        channel: 'orders/SHOP-01',
        amount: 14500000,
        type: TransactionType.income,
        status: TransactionStatus.completed,
        timestamp: now.subtract(const Duration(minutes: 35)),
        counterparty: 'Rumahonline Jaya',
        note: 'Settlement otomatis terverifikasi.',
      ),
      TransactionItem(
        id: 'TRX-002',
        title: 'Penggajian Teknisi & Lapangan',
        referenceCode: 'PAY-2026-12',
        category: 'Gaji Karyawan',
        channel: 'matrix_payroll',
        amount: 58000000,
        type: TransactionType.expense,
        status: TransactionStatus.completed,
        timestamp: now.subtract(const Duration(hours: 3)),
        counterparty: 'Tim Operasional',
        note: 'Batch transfer bulanan.',
      ),
      TransactionItem(
        id: 'TRX-003',
        title: 'Pengadaan Kabel LAN Shielded & RS485',
        referenceCode: 'INV-4410',
        category: 'Infrastruktur & Telemetri',
        channel: 'matrix_cashflow',
        amount: 6400000,
        type: TransactionType.expense,
        status: TransactionStatus.pending,
        timestamp: now.subtract(const Duration(days: 1, hours: 2)),
        counterparty: 'CV Sentosa Kabel',
        note: 'Menunggu approval bendahara.',
      ),
      TransactionItem(
        id: 'TRX-004',
        title: 'Top-up Paket Node Mikrotik & CCTV',
        referenceCode: 'INV-4388',
        category: 'Jaringan',
        channel: 'admin_mikrotik',
        amount: 1850000,
        type: TransactionType.expense,
        status: TransactionStatus.failed,
        timestamp: now.subtract(const Duration(days: 2)),
        counterparty: 'Gateway ISP',
        note: 'Timeout saat otorisasi kartu.',
      ),
    ];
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

  Future<void> _refreshTransactions() async {
    if (_isSyncing) return;
    setState(() => _isSyncing = true);
    try {
      await Future<void>.delayed(const Duration(milliseconds: 550));
      unawaited(
        _unifiedService
            .logEvent(
              appKey: MatrixAppSource.sellerSphere.key,
              appLabel: MatrixAppSource.sellerSphere.label,
              eventName: 'transaction_refreshed',
            )
            .catchError((_) {}),
      );
    } catch (e, st) {
      unawaited(
        _unifiedService
            .logError(
              app: MatrixAppSource.sellerSphere,
              message: 'Gagal menyegarkan TransactionScreen',
              error: e,
              stackTrace: st,
            )
            .catchError((_) {}),
      );
    } finally {
      if (mounted) {
        setState(() => _isSyncing = false);
      }
    }
  }

  void _showTransactionSheet(TransactionItem item) {
    unawaited(
      _unifiedService
          .logEvent(
            appKey: MatrixAppSource.sellerSphere.key,
            appLabel: MatrixAppSource.sellerSphere.label,
            eventName: 'transaction_detail_viewed',
            params: <String, Object?>{
              'transaction_id': item.id,
              'reference_code': item.referenceCode,
              'type': item.type.name,
              'status': item.status.name,
            },
          )
          .catchError((_) {}),
    );
    final scheme = Theme.of(context).colorScheme;
    final isIncome = item.type == TransactionType.income;
    final amountColor =
        isIncome ? const Color(0xFF16A34A) : const Color(0xFFDC2626);

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${item.referenceCode} • ${item.channel}',
                  style: TextStyle(color: scheme.onSurfaceVariant),
                ),
                const Divider(height: 20),
                _TrxDetailRow(
                  label: 'Nominal',
                  value:
                      '${isIncome ? '+' : '-'} Rp ${item.amount.toStringAsFixed(0)}',
                  valueColor: amountColor,
                ),
                _TrxDetailRow(label: 'Kategori', value: item.category),
                _TrxDetailRow(label: 'Status', value: item.status.name),
                if (item.counterparty != null)
                  _TrxDetailRow(label: 'Pihak', value: item.counterparty!),
                if (item.note != null && item.note!.isNotEmpty)
                  _TrxDetailRow(label: 'Catatan', value: item.note!),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      appBar: TransactionAppBar(
        totalCount: _items.length,
        isSearching: _isSearching,
        isSyncing: _isSyncing,
        typeFilter: _typeFilter,
        searchController: _searchController,
        onSearchChanged: (value) => setState(() => _searchQuery = value),
        onToggleSearch: _toggleSearch,
        onTypeFilterChanged: (next) => setState(() => _typeFilter = next),
        onRefresh: _refreshTransactions,
        onOpenEndDrawer: () => _scaffoldKey.currentState?.openEndDrawer(),
      ),
      drawer: TransactionMainDrawer(
        company: _company,
        activeFilter: _typeFilter,
        onSelectFilter: (next) => setState(() => _typeFilter = next),
        onNavigateHome: () => context.go(AppRoutes.home),
        onNavigateProduct: () => AppNavigation.pushToProduct(context),
        onNavigateFinancial: () => AppNavigation.pushToFinancial(context),
        onNavigateManagement: () => AppNavigation.pushToManagement(context),
        onNavigateStreaming: () => AppNavigation.pushToLiveStreaming(context),
        onNavigateNotifications: () => AppNavigation.pushToNotification(context),
        onNavigateSettings: () => AppNavigation.pushToSettings(context),
      ),
      endDrawer: TransactionEndDrawer(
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
      body: TransactionBody(
        items: _items,
        searchQuery: _searchQuery,
        typeFilter: _typeFilter,
        onRefresh: _refreshTransactions,
        onItemTap: _showTransactionSheet,
      ),
    );
  }
}

class _TrxDetailRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _TrxDetailRow({
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 84,
            child: Text(
              label,
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: valueColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
