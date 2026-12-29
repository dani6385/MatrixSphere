import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:seller_sphere/navigations/seller_role_guard.dart';
import 'package:seller_sphere/presentations/features/product/data/product_data.dart';
import 'package:seller_sphere/presentations/screens/transaction/data/transaction_data.dart';
import 'package:shared_services/shared_services.dart';

class _OfflineCartLine {
  final SellerProductItem product;
  final int quantity;

  const _OfflineCartLine({
    required this.product,
    required this.quantity,
  });

  int get subtotal => product.price * quantity;

  _OfflineCartLine copyWith({int? quantity}) => _OfflineCartLine(
        product: product,
        quantity: quantity ?? this.quantity,
      );
}

class _SellerOrderRecord {
  final String orderId;
  final String shopId;
  final String buyerId;
  final String buyerName;
  final String channel;
  final String paymentMethod;
  final String status; // pending | preparing | ready | completed | cancelled
  final String note;
  final int totalAmount;
  final int createdAtMs;
  final List<Map<String, dynamic>> items;

  const _SellerOrderRecord({
    required this.orderId,
    required this.shopId,
    required this.buyerId,
    required this.buyerName,
    required this.channel,
    required this.paymentMethod,
    required this.status,
    required this.note,
    required this.totalAmount,
    required this.createdAtMs,
    required this.items,
  });

  bool get needsPreparation => status == 'pending' || status == 'preparing';

  factory _SellerOrderRecord.fromRtdbMap({
    required String orderId,
    required String fallbackShopId,
    required Map<dynamic, dynamic> map,
  }) {
    int parseInt(Object? raw) {
      if (raw is int) return raw;
      if (raw is num) return raw.toInt();
      return int.tryParse('$raw') ?? 0;
    }

    String readStr(Object? raw, {String fallback = ''}) {
      if (raw == null) return fallback;
      final s = raw.toString().trim();
      return s.isEmpty ? fallback : s;
    }

    final parsedItems = <Map<String, dynamic>>[];
    final rawItems = map['items'];
    if (rawItems is Map) {
      for (final entry in rawItems.entries) {
        if (entry.value is Map) {
          final itemMap = Map<String, dynamic>.from(entry.value as Map);
          itemMap.putIfAbsent('productId', () => entry.key.toString());
          parsedItems.add(itemMap);
        }
      }
    } else if (rawItems is List) {
      for (final entry in rawItems) {
        if (entry is Map) {
          parsedItems.add(Map<String, dynamic>.from(entry));
        }
      }
    }

    return _SellerOrderRecord(
      orderId: readStr(map['orderId'], fallback: orderId),
      shopId: readStr(map['shopId'], fallback: fallbackShopId),
      buyerId: readStr(map['buyerId'], fallback: 'guest-offline'),
      buyerName: readStr(map['buyerName'], fallback: 'Pembeli Offline'),
      channel: readStr(map['channel'], fallback: 'online'),
      paymentMethod: readStr(map['paymentMethod'], fallback: 'Tunai'),
      status: readStr(map['status'], fallback: 'pending').toLowerCase(),
      note: readStr(map['note']),
      totalAmount: parseInt(map['totalAmount']),
      createdAtMs: parseInt(map['createdAt']),
      items: parsedItems,
    );
  }
}

class TransactionBody extends StatefulWidget {
  final List<TransactionItem> items;
  final String searchQuery;
  final TransactionType? typeFilter;
  final Future<void> Function()? onRefresh;
  final ValueChanged<TransactionItem>? onItemTap;

  const TransactionBody({
    super.key,
    required this.items,
    this.searchQuery = '',
    this.typeFilter,
    this.onRefresh,
    this.onItemTap,
  });

  @override
  State<TransactionBody> createState() => _TransactionBodyState();
}

class _TransactionBodyState extends State<TransactionBody>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final TextEditingController _buyerUidCtrl = TextEditingController();
  final TextEditingController _buyerNameCtrl = TextEditingController();
  final TextEditingController _noteCtrl = TextEditingController();
  final TextEditingController _productSearchCtrl = TextEditingController();

  final Map<String, _OfflineCartLine> _cart = <String, _OfflineCartLine>{};
  List<SellerProductItem> _products = const <SellerProductItem>[];
  List<_SellerOrderRecord> _orders = const <_SellerOrderRecord>[];

  String _paymentMethod = 'Tunai';
  String _orderStatusFilter = 'semua';
  String _productSearchQuery = '';
  bool _isLoadingProducts = false;
  bool _isLoadingOrders = false;
  bool _isSubmittingOrder = false;
  String? _updatingOrderId;
  String? _activeShopId;
  String? _errorMessage;

  StreamSubscription<DatabaseEvent>? _productsSub;
  StreamSubscription<DatabaseEvent>? _ordersSub;

  bool get _canOperateSeller {
    final session = SellerRoleGuard.instance.session;
    return session.canAccessSellerSphere &&
        _activeShopId != null &&
        _activeShopId!.isNotEmpty;
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    SellerRoleGuard.instance.addListener(_handleGuardChanged);
    _syncShopAndListen();
  }

  @override
  void dispose() {
    SellerRoleGuard.instance.removeListener(_handleGuardChanged);
    _productsSub?.cancel();
    _ordersSub?.cancel();
    _tabController.dispose();
    _buyerUidCtrl.dispose();
    _buyerNameCtrl.dispose();
    _noteCtrl.dispose();
    _productSearchCtrl.dispose();
    super.dispose();
  }

  void _handleGuardChanged() {
    if (!mounted) return;
    final nextShopId = SellerRoleGuard.instance.session.shopId?.trim();
    if (nextShopId != _activeShopId) {
      _syncShopAndListen();
    } else {
      setState(() {});
    }
  }

  void _syncShopAndListen() {
    _productsSub?.cancel();
    _ordersSub?.cancel();
    _productsSub = null;
    _ordersSub = null;

    final shopId = SellerRoleGuard.instance.session.shopId?.trim();
    _activeShopId = (shopId != null && shopId.isNotEmpty) ? shopId : null;

    if (_activeShopId == null || Firebase.apps.isEmpty) {
      if (mounted) {
        setState(() {
          _products = const <SellerProductItem>[];
          _orders = const <_SellerOrderRecord>[];
          _isLoadingProducts = false;
          _isLoadingOrders = false;
          _errorMessage = null;
        });
      }
      return;
    }

    final currentShopId = _activeShopId!;
    unawaited(_refreshAll());

    try {
      _productsSub = FirebaseDatabase.instance
          .ref(RtdbService.productsPath(currentShopId))
          .onValue
          .listen((event) {
            _applyProductsValue(event.snapshot.value, currentShopId);
          }, onError: (_) {});

      _ordersSub = FirebaseDatabase.instance
          .ref('orders/$currentShopId')
          .onValue
          .listen((event) {
            _applyOrdersValue(event.snapshot.value, currentShopId);
          }, onError: (_) {});
    } catch (_) {
      // Fallback refresh manual tetap tersedia.
    }
  }

  void _applyProductsValue(Object? value, String shopId) {
    if (!mounted) return;
    final items = <SellerProductItem>[];
    if (value is Map) {
      for (final entry in value.entries) {
        if (entry.value is Map) {
          items.add(
            SellerProductItem.fromRtdbMap(
              id: entry.key.toString(),
              fallbackShopId: shopId,
              map: entry.value as Map<dynamic, dynamic>,
            ),
          );
        }
      }
      items.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    }
    setState(() {
      _products = items;
      _isLoadingProducts = false;
      // Sinkronkan referensi produk & batas stok pada keranjang.
      for (final key in _cart.keys.toList()) {
        final found = items.where((p) => p.id == key).firstOrNull;
        if (found == null || found.stock <= 0) {
          _cart.remove(key);
        } else {
          final currentQty = _cart[key]!.quantity;
          _cart[key] = _OfflineCartLine(
            product: found,
            quantity: currentQty.clamp(1, found.stock),
          );
        }
      }
    });
  }

  void _applyOrdersValue(Object? value, String shopId) {
    if (!mounted) return;
    final list = <_SellerOrderRecord>[];
    if (value is Map) {
      for (final entry in value.entries) {
        if (entry.value is Map) {
          list.add(
            _SellerOrderRecord.fromRtdbMap(
              orderId: entry.key.toString(),
              fallbackShopId: shopId,
              map: entry.value as Map<dynamic, dynamic>,
            ),
          );
        }
      }
      list.sort((a, b) => b.createdAtMs.compareTo(a.createdAtMs));
    }
    setState(() {
      _orders = list;
      _isLoadingOrders = false;
    });
  }

  Future<void> _refreshAll() async {
    final shopId = _activeShopId;
    if (shopId == null || Firebase.apps.isEmpty) {
      await widget.onRefresh?.call();
      return;
    }

    if (mounted) {
      setState(() {
        _isLoadingProducts = true;
        _isLoadingOrders = true;
        _errorMessage = null;
      });
    }

    try {
      final results = await Future.wait<Map<String, dynamic>?>([
        rtdbService
            .getMap(RtdbService.productsPath(shopId))
            .catchError((_) => null),
        rtdbService.getMap('orders/$shopId').catchError((_) => null),
      ]);
      _applyProductsValue(results[0], shopId);
      _applyOrdersValue(results[1], shopId);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoadingProducts = false;
        _isLoadingOrders = false;
        _errorMessage = 'Gagal memuat data RTDB: $e';
      });
    }
    await widget.onRefresh?.call();
  }

  void _changeCartQty(SellerProductItem product, int delta) {
    if (!_canOperateSeller) {
      _showSnack(
        'Login sebagai seller terverifikasi untuk membuat transaksi offline.',
        isError: true,
      );
      return;
    }
    if (product.stock <= 0 && delta > 0) {
      _showSnack('Stok "${product.name}" habis.', isError: true);
      return;
    }

    setState(() {
      final existing = _cart[product.id];
      final nextQty = (existing?.quantity ?? 0) + delta;
      if (nextQty <= 0) {
        _cart.remove(product.id);
      } else if (nextQty > product.stock) {
        _showSnack('Maksimal stok tersedia: ${product.stock}.');
      } else {
        _cart[product.id] = _OfflineCartLine(product: product, quantity: nextQty);
      }
    });
  }

  int get _cartTotal =>
      _cart.values.fold<int>(0, (sum, line) => sum + line.subtotal);

  int get _cartItemCount =>
      _cart.values.fold<int>(0, (sum, line) => sum + line.quantity);

  Future<void> _submitOfflineOrder() async {
    final shopId = _activeShopId;
    if (!_canOperateSeller || shopId == null) {
      _showSnack(
        'Hanya seller terverifikasi yang dapat membuat pesanan offline.',
        isError: true,
      );
      return;
    }
    if (_cart.isEmpty) {
      _showSnack('Pilih minimal 1 produk terlebih dahulu.');
      return;
    }
    if (_isSubmittingOrder) return;

    setState(() => _isSubmittingOrder = true);

    final buyerUid = _buyerUidCtrl.text.trim().isEmpty
        ? 'guest-offline'
        : _buyerUidCtrl.text.trim();
    final buyerName = _buyerNameCtrl.text.trim().isEmpty
        ? (buyerUid == 'guest-offline' ? 'Pembeli Offline' : 'UID Buyer')
        : _buyerNameCtrl.text.trim();
    final note = _noteCtrl.text.trim();
    final actorUid = FirebaseAuth.instance.currentUser?.uid.trim() ?? '';
    final orderId = 'ORD-${DateTime.now().millisecondsSinceEpoch}';

    final itemsMap = <String, Object?>{
      for (final line in _cart.values)
        line.product.id: <String, Object?>{
          'productId': line.product.id,
          'sku': line.product.sku,
          'name': line.product.name,
          'price': line.product.price,
          'quantity': line.quantity,
          'subtotal': line.subtotal,
          'productType': line.product.productType,
        },
    };

    try {
      // 1. Simpan pesanan ke orders/$shopId/$orderId agar langsung masuk tab Order.
      await rtdbService.setData('orders/$shopId/$orderId', {
        'orderId': orderId,
        'shopId': shopId,
        'buyerId': buyerUid,
        'buyerName': buyerName,
        'channel': 'offline_pos',
        'paymentMethod': _paymentMethod,
        'status': 'preparing',
        'items': itemsMap,
        'totalAmount': _cartTotal,
        if (note.isNotEmpty) 'note': note,
        if (actorUid.isNotEmpty) 'createdByUid': actorUid,
        'createdAt': ServerValue.timestamp,
        'updatedAt': ServerValue.timestamp,
      });

      // 2. Kurangi stok & tambah terjual pada masing-masing produk.
      for (final line in _cart.values) {
        final nextStock = (line.product.stock - line.quantity).clamp(0, 999999);
        final nextSold = line.product.sold + line.quantity;
        await rtdbService.updateProduct(
          shopId: shopId,
          productId: line.product.id,
          updates: {
            'stock': nextStock,
            'sold': nextSold,
            'isActive': nextStock == 0 ? false : line.product.isActive,
            'updatedAt': ServerValue.timestamp,
          },
        );
      }

      if (!mounted) return;
      setState(() {
        _cart.clear();
        _noteCtrl.clear();
        _isSubmittingOrder = false;
      });
      _showSnack('Pesanan offline $orderId berhasil dibuat & masuk antrean Order.');
      _tabController.animateTo(1);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSubmittingOrder = false);
      _showSnack('Gagal membuat pesanan offline: $e', isError: true);
    }
  }

  Future<void> _updateOrderStatus(
    _SellerOrderRecord order,
    String nextStatus,
  ) async {
    final shopId = _activeShopId;
    if (!_canOperateSeller || shopId == null || _updatingOrderId != null) return;

    setState(() => _updatingOrderId = order.orderId);
    final actorUid = FirebaseAuth.instance.currentUser?.uid.trim() ?? '';

    try {
      await rtdbService.updateData('orders/$shopId/${order.orderId}', {
        'status': nextStatus,
        'updatedAt': ServerValue.timestamp,
        if (actorUid.isNotEmpty) 'updatedByUid': actorUid,
      });
      _showSnack('Status ${order.orderId} diperbarui ke ${_orderStatusMeta(nextStatus).$1}.');
    } catch (e) {
      _showSnack('Gagal memperbarui status order: $e', isError: true);
    } finally {
      if (mounted) setState(() => _updatingOrderId = null);
    }
  }

  (String label, Color color) _orderStatusMeta(String status) {
    return switch (status.toLowerCase()) {
      'pending' => ('Menunggu', Colors.orange),
      'preparing' => ('Disiapkan', Colors.blue),
      'ready' => ('Siap Diambil', Colors.teal),
      'completed' => ('Selesai', const Color(0xFF16A34A)),
      'cancelled' => ('Dibatalkan', Colors.red),
      _ => (status, Colors.grey),
    };
  }

  String _formatOrderTime(int ms) {
    if (ms <= 0) return '-';
    final dt = DateTime.fromMillisecondsSinceEpoch(ms).toLocal();
    return '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year} '
        '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? Theme.of(context).colorScheme.error : null,
        ),
      );
  }

  double _bottomPadding(BuildContext context) =>
      MediaQuery.viewPaddingOf(context).bottom + 96.0;

  @override
  Widget build(BuildContext context) {
    final pendingOrderCount = _orders.where((o) => o.needsPreparation).length;

    return Column(
      children: [
        Material(
          color: Theme.of(context).colorScheme.surface,
          child: TabBar(
            controller: _tabController,
            tabs: [
              Tab(
                icon: const Icon(Icons.point_of_sale_outlined),
                text: _cartItemCount > 0
                    ? 'Transaksi ($_cartItemCount)'
                    : 'Transaksi',
              ),
              Tab(
                icon: const Icon(Icons.inventory_outlined),
                text: pendingOrderCount > 0
                    ? 'Order ($pendingOrderCount)'
                    : 'Order',
              ),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildOfflineTransactionTab(context),
              _buildOrderTab(context),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSellerStatusBanner(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = _canOperateSeller ? Colors.green : Colors.orange;

    return Card(
      elevation: 0,
      color: color.withValues(alpha: 0.10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: color.withValues(alpha: 0.4)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            Icon(
              _canOperateSeller
                  ? Icons.storefront_rounded
                  : Icons.lock_outline_rounded,
              size: 18,
              color: color,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                _canOperateSeller
                    ? 'Kasir Offline aktif • Toko: $_activeShopId'
                    : 'Mode lihat saja — login sebagai seller terverifikasi '
                      'untuk mencatat transaksi offline & memproses order.',
                style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOfflineTransactionTab(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final q = (_productSearchQuery.trim().isNotEmpty
            ? _productSearchQuery
            : widget.searchQuery)
        .trim()
        .toLowerCase();

    final visibleProducts = _products.where((p) {
      if (p.isDraft) return false;
      if (q.isEmpty) return true;
      return p.name.toLowerCase().contains(q) ||
          p.sku.toLowerCase().contains(q) ||
          p.category.toLowerCase().contains(q);
    }).toList();

    return RefreshIndicator(
      onRefresh: _refreshAll,
      child: ListView(
        padding: EdgeInsets.fromLTRB(16, 12, 16, _bottomPadding(context)),
        children: [
          _buildSellerStatusBanner(context),
          if (_errorMessage != null) ...[
            const SizedBox(height: 8),
            Text(
              _errorMessage!,
              style: TextStyle(color: scheme.error, fontSize: 12),
            ),
          ],
          const SizedBox(height: 12),

          // Identitas Pembeli Offline (Buyer UID)
          Card(
            elevation: 0.5,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Data Pembeli Offline',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _buyerUidCtrl,
                          enabled: _canOperateSeller && !_isSubmittingOrder,
                          decoration: const InputDecoration(
                            labelText: 'Buyer UID',
                            hintText: 'UID Shop Sphere / guest-offline',
                            prefixIcon: Icon(Icons.person_outline),
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton(
                        onPressed: (_canOperateSeller && !_isSubmittingOrder)
                            ? () => setState(() {
                                _buyerUidCtrl.text = 'guest-offline';
                                if (_buyerNameCtrl.text.trim().isEmpty) {
                                  _buyerNameCtrl.text = 'Pembeli Offline';
                                }
                              })
                            : null,
                        child: const Text('Tamu'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _buyerNameCtrl,
                    enabled: _canOperateSeller && !_isSubmittingOrder,
                    decoration: const InputDecoration(
                      labelText: 'Nama Pembeli (opsional)',
                      prefixIcon: Icon(Icons.badge_outlined),
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Pencarian Produk
          TextField(
            controller: _productSearchCtrl,
            onChanged: (v) => setState(() => _productSearchQuery = v),
            decoration: const InputDecoration(
              hintText: 'Cari produk / SKU / Voucher WiFi...',
              prefixIcon: Icon(Icons.search),
              border: OutlineInputBorder(),
              isDense: true,
            ),
          ),
          const SizedBox(height: 12),

          // Ringkasan Keranjang Offline (tampil saat ada item)
          if (_cart.isNotEmpty) ...[
            Card(
              elevation: 0,
              color: scheme.primaryContainer.withValues(alpha: 0.45),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(color: scheme.primary.withValues(alpha: 0.3)),
              ),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Keranjang Offline ($_cartItemCount item)',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        TextButton(
                          onPressed: _isSubmittingOrder
                              ? null
                              : () => setState(() => _cart.clear()),
                          child: const Text('Kosongkan'),
                        ),
                      ],
                    ),
                    ..._cart.values.map(
                      (line) => Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                '${line.quantity}× ${line.product.name}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Text(
                              ProductData.formatRupiah(line.subtotal),
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const Divider(height: 16),
                    Wrap(
                      spacing: 8,
                      children: ['Tunai', 'Transfer', 'QRIS'].map((method) {
                        return ChoiceChip(
                          label: Text(method),
                          selected: _paymentMethod == method,
                          visualDensity: VisualDensity.compact,
                          onSelected: (_) =>
                              setState(() => _paymentMethod = method),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _noteCtrl,
                      enabled: !_isSubmittingOrder,
                      decoration: const InputDecoration(
                        labelText: 'Catatan transaksi (opsional)',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Total Bayar',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          ProductData.formatRupiah(_cartTotal),
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: scheme.primary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed:
                          _isSubmittingOrder ? null : _submitOfflineOrder,
                      icon: _isSubmittingOrder
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.check_circle_outline),
                      label: Text(
                        _isSubmittingOrder
                            ? 'Membuat Pesanan...'
                            : 'Buat Pesanan Offline',
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],

          Text(
            'Pilih Produk untuk Dibeli Offline',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),

          if (_isLoadingProducts)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (visibleProducts.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(
                child: Text('Belum ada produk tersedia pada toko ini.'),
              ),
            )
          else
            ...visibleProducts.map((product) {
              final qtyInCart = _cart[product.id]?.quantity ?? 0;
              return Card(
                elevation: 0.5,
                margin: const EdgeInsets.only(bottom: 8),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: scheme.primary.withValues(alpha: 0.12),
                        child: Icon(
                          product.isMikrotikVoucher
                              ? Icons.confirmation_number_outlined
                              : Icons.inventory_2_outlined,
                          color: scheme.primary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              product.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              '${ProductData.formatRupiah(product.price)} • '
                              'Stok: ${product.stock}',
                              style: TextStyle(
                                fontSize: 12,
                                color: product.isOutOfStock
                                    ? scheme.error
                                    : scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (qtyInCart > 0)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              onPressed: () => _changeCartQty(product, -1),
                              icon: const Icon(Icons.remove_circle_outline),
                            ),
                            Text(
                              '$qtyInCart',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              onPressed: qtyInCart < product.stock
                                  ? () => _changeCartQty(product, 1)
                                  : null,
                              icon: const Icon(Icons.add_circle_outline),
                            ),
                          ],
                        )
                      else
                        FilledButton.tonalIcon(
                          onPressed: (_canOperateSeller && !product.isOutOfStock)
                              ? () => _changeCartQty(product, 1)
                              : null,
                          icon: const Icon(Icons.add_shopping_cart, size: 16),
                          label: const Text('Tambah'),
                        ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildOrderTab(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final filteredOrders = _orders.where((o) {
      if (_orderStatusFilter == 'semua') return true;
      if (_orderStatusFilter == 'perlu_disiapkan') return o.needsPreparation;
      return o.status == _orderStatusFilter;
    }).toList();

    return RefreshIndicator(
      onRefresh: _refreshAll,
      child: ListView(
        padding: EdgeInsets.fromLTRB(16, 12, 16, _bottomPadding(context)),
        children: [
          _buildSellerStatusBanner(context),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: const [
                ('semua', 'Semua'),
                ('perlu_disiapkan', 'Perlu Disiapkan'),
                ('ready', 'Siap Diambil'),
                ('completed', 'Selesai'),
                ('cancelled', 'Dibatalkan'),
              ].map((entry) {
                final (key, label) = entry;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(label),
                    selected: _orderStatusFilter == key,
                    visualDensity: VisualDensity.compact,
                    onSelected: (_) =>
                        setState(() => _orderStatusFilter = key),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 12),

          if (_isLoadingOrders)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (filteredOrders.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 48),
              child: Column(
                children: [
                  Icon(
                    Icons.inventory_outlined,
                    size: 52,
                    color: scheme.onSurfaceVariant.withValues(alpha: 0.6),
                  ),
                  const SizedBox(height: 10),
                  const Text('Belum ada pesanan yang perlu disiapkan.'),
                ],
              ),
            )
          else
            ...filteredOrders.map((order) {
              final (statusLabel, statusColor) = _orderStatusMeta(order.status);
              final isBusy = _updatingOrderId == order.orderId;
              final isOffline = order.channel.contains('offline');

              return Card(
                elevation: 0.5,
                margin: const EdgeInsets.only(bottom: 10),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Chip(
                            label: Text(
                              isOffline ? 'Offline' : 'Online',
                              style: const TextStyle(fontSize: 11),
                            ),
                            visualDensity: VisualDensity.compact,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              order.orderId,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: 'monospace',
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          Text(
                            statusLabel,
                            style: TextStyle(
                              color: statusColor,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${order.buyerName} • UID: ${order.buyerId}',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      Text(
                        '${order.paymentMethod} • ${_formatOrderTime(order.createdAtMs)}',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const Divider(height: 14),
                      ...order.items.map((item) {
                        final qty = item['quantity'] ?? 1;
                        final name = item['name'] ?? item['productId'] ?? '-';
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 2),
                          child: Text(
                            '• $qty× $name',
                            style: const TextStyle(fontSize: 13),
                          ),
                        );
                      }),
                      if (order.note.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Catatan: ${order.note}',
                          style: TextStyle(
                            fontSize: 12,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            ProductData.formatRupiah(order.totalAmount),
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                              color: scheme.primary,
                            ),
                          ),
                          if (_canOperateSeller &&
                              order.status != 'completed' &&
                              order.status != 'cancelled')
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (order.needsPreparation)
                                  TextButton(
                                    onPressed: isBusy
                                        ? null
                                        : () => _updateOrderStatus(
                                              order,
                                              'cancelled',
                                            ),
                                    child: const Text('Batal'),
                                  ),
                                const SizedBox(width: 4),
                                FilledButton.tonal(
                                  onPressed: isBusy
                                      ? null
                                      : () {
                                          final next = switch (order.status) {
                                            'pending' => 'preparing',
                                            'preparing' => 'ready',
                                            'ready' => 'completed',
                                            _ => 'completed',
                                          };
                                          _updateOrderStatus(order, next);
                                        },
                                  child: Text(
                                    isBusy
                                        ? '...'
                                        : switch (order.status) {
                                            'pending' => 'Siapkan',
                                            'preparing' => 'Tandai Siap',
                                            'ready' => 'Selesaikan',
                                            _ => 'Selesaikan',
                                          },
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}
