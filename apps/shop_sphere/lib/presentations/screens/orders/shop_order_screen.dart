// D:\matrixsphere\apps\shop_sphere\lib\presentations\screens\orders\order_screen.dart
import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';
import 'package:shared_services/shared_services.dart';
import 'package:shared_ui/shared_ui.dart';
import 'package:shop_sphere/services/shop_order_repository.dart';

import 'widgets/shop_appbar.dart';
import 'widgets/shop_body.dart';
import 'widgets/shop_end_drawer.dart';
import 'widgets/shop_main_drawer.dart';

class OrderScreen extends StatefulWidget {
  const OrderScreen({super.key});

  @override
  State<OrderScreen> createState() => _OrderScreenState();
}

class _OrderScreenState extends State<OrderScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final ShopOrderRepository _orderRepository = ShopOrderRepository();

  bool _isLoading = false;
  String? _errorMessage;
  ShopOrderStatus? _selectedStatus;
  OrderSortOption _sortOption = OrderSortOption.newest;
  String _searchQuery = '';

  List<ShopOrderItem> _orders = const [];

  @override
  void initState() {
    super.initState();
    UnifiedService.instance.setCurrentRoute('/orders');
    unawaited(
      UnifiedService.instance
          .logScreenView(
            appKey: MatrixAppSource.shopSphere.key,
            appLabel: MatrixAppSource.shopSphere.label,
            screenName: 'order_screen',
            screenClass: 'OrderScreen',
          )
          .catchError((_) {}),
    );
    unawaited(_reloadOrders());
  }

  Future<void> _reloadOrders() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final orders = await _orderRepository.loadOrders(
      shopUid: matrixSessionAuth.shopUid,
    );
    if (!mounted) return;
    setState(() {
      _orders = orders;
      _isLoading = false;
    });
    } catch (e, stack) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Gagal memuat riwayat pesanan.';
      });
      unawaited(
        UnifiedService.instance
            .logError(
              app: MatrixAppSource.shopSphere,
              message: 'Gagal memuat OrderScreen',
              error: e,
              stackTrace: stack,
            )
            .catchError((_) {}),
      );
    }
  }

  List<ShopOrderItem> get _filteredOrders {
    final query = _searchQuery.trim().toLowerCase();
    final list = _orders.where((order) {
      final matchesStatus =
          _selectedStatus == null || order.status == _selectedStatus;
      if (!matchesStatus) return false;
      if (query.isEmpty) return true;

      return order.code.toLowerCase().contains(query) ||
          order.shopName.toLowerCase().contains(query) ||
          order.summaryTitle.toLowerCase().contains(query) ||
          (order.trackingNumber?.toLowerCase().contains(query) ?? false);
    }).toList();

    switch (_sortOption) {
      case OrderSortOption.newest:
        break;
      case OrderSortOption.oldest:
        return list.reversed.toList();
      case OrderSortOption.highestTotal:
        list.sort((a, b) => b.totalAmount.compareTo(a.totalAmount));
        break;
      case OrderSortOption.lowestTotal:
        list.sort((a, b) => a.totalAmount.compareTo(b.totalAmount));
        break;
    }
    return list;
  }

  void _applyDrawerFilter({
    required ShopOrderStatus? status,
    required OrderSortOption sort,
    required String query,
  }) {
    setState(() {
      _selectedStatus = status;
      _sortOption = sort;
      _searchQuery = query;
    });
  }

  void _resetDrawerFilter() {
    setState(() {
      _selectedStatus = null;
      _sortOption = OrderSortOption.newest;
      _searchQuery = '';
    });
  }

  void _handleTapOrder(ShopOrderItem order) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Detail Pesanan ${order.code}',
              style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 8),
            Text('Toko: ${order.shopName}'),
            Text('Ringkasan: ${order.summaryTitle} (${order.itemCount} item)'),
            Text('Status: ${order.status.label}'),
            Text('Pengiriman: ${order.courier}'),
            if (order.trackingNumber != null &&
                order.trackingNumber!.trim().isNotEmpty)
              Text('No. Resi: ${order.trackingNumber!.trim()}'),
            Text('Waktu: ${order.createdAtLabel}'),
          ],
        ),
      ),
    );
  }

  void _handleReorder(ShopOrderItem order) {
    unawaited(
      UnifiedService.instance
          .logEvent(
            appKey: MatrixAppSource.shopSphere.key,
            appLabel: MatrixAppSource.shopSphere.label,
            eventName: 'reorder_clicked',
            params: <String, Object?>{
              'order_id': order.id,
              'order_code': order.code,
            },
          )
          .catchError((_) {}),
    );

    showCenterSnackBar(
      context,
      'Item dari ${order.code} disiapkan ke keranjang.',
    );
    AppNavigation.pushToCart(context);
  }

  Future<void> _handleLogout() async {
    matrixSessionAuth.signOutSession();
    await FirebaseAuth.instance.signOut();
    if (!mounted) return;
    AppNavigation.pushLoginOption(context);
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final visibleOrders = _filteredOrders;
    final activeFilterLabel = _selectedStatus?.shortLabel ??
        (_searchQuery.trim().isNotEmpty ? 'Pencarian' : 'Semua');

    return Scaffold(
      key: _scaffoldKey,
      appBar: OrderAppBar(
        orderCount: visibleOrders.length,
        activeFilterLabel: activeFilterLabel,
        onRefresh: _reloadOrders,
        onOpenFilterDrawer: () => _scaffoldKey.currentState?.openEndDrawer(),
      ),
      drawer: OrderMainDrawer(
        userName: user?.displayName,
        userEmail: user?.email ?? matrixSessionAuth.activeUserEmail,
        shopUid: matrixSessionAuth.shopUid ?? user?.uid,
        shopId: matrixSessionAuth.shopId,
        onGoHome: () => AppNavigation.goToHome(context),
        onGoCart: () => AppNavigation.pushToCart(context),
        onGoUserProfile: () => AppNavigation.pushToUserProfile(context),
        onLogout: _handleLogout,
      ),
      endDrawer: OrderEndDrawer(
        initialStatus: _selectedStatus,
        initialSort: _sortOption,
        initialQuery: _searchQuery,
        onApply: _applyDrawerFilter,
        onReset: _resetDrawerFilter,
      ),
      body: OrderBody(
        orders: visibleOrders,
        isLoading: _isLoading,
        errorMessage: _errorMessage,
        selectedStatus: _selectedStatus,
        onSelectStatus: (status) => setState(() => _selectedStatus = status),
        onTapOrder: _handleTapOrder,
        onReorder: _handleReorder,
        onBrowseCatalog: () => AppNavigation.goToHome(context),
      ),
    );
  }
}
