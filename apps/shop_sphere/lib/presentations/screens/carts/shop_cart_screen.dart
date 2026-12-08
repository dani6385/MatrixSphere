import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:shared_services/shared_services.dart';

class ShopCartItem {
  final String id;
  final String shopId;
  final String shopName;
  final String name;
  final int price;
  final int stock;
  final int qty;

  const ShopCartItem({
    required this.id,
    required this.shopId,
    required this.shopName,
    required this.name,
    required this.price,
    required this.stock,
    required this.qty,
  });

  int get subtotal => price * qty;

  ShopCartItem copyWith({
    int? qty,
    int? stock,
  }) {
    return ShopCartItem(
      id: id,
      shopId: shopId,
      shopName: shopName,
      name: name,
      price: price,
      stock: stock ?? this.stock,
      qty: qty ?? this.qty,
    );
  }
}

class ShopCartScreen extends StatefulWidget {
  final String userId;

  const ShopCartScreen({
    super.key,
    this.userId = '',
  });

  @override
  State<ShopCartScreen> createState() => _ShopCartScreenState();
}

class _ShopCartScreenState extends State<ShopCartScreen> {
  static const String _appKey = 'shop_sphere';
  static const String _appTitle = 'Shop Sphere';
  static const String _packageName = 'com.Shop.sphere';

  final DatabaseReference _db = FirebaseDatabase.instance.ref();
  bool _isCheckingOut = false;

  // Contoh item awal di keranjang; bisa dihubungkan ke state/provider keranjang utama
  final List<ShopCartItem> _items = [];

  String get _effectiveUserId {
    if (widget.userId.trim().isNotEmpty) return widget.userId.trim();
    return FirebaseAuth.instance.currentUser?.uid ?? '';
  }

  @override
  void initState() {
    super.initState();
    crashlyticsService.setCustomKey('app_name', _appKey);
    crashlyticsService.setCustomKey('screen', 'ShopCartScreen');
  }

  int get _totalAmount =>
      _items.fold<int>(0, (sum, item) => sum + item.subtotal);

  int get _totalQty => _items.fold<int>(0, (sum, item) => sum + item.qty);

  String _formatCurrency(int amount) {
    final str = amount.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) buffer.write('.');
      buffer.write(str[i]);
    }
    return 'Rp $buffer';
  }

  void _updateQty(int index, int delta) {
    if (index < 0 || index >= _items.length) return;
    final current = _items[index];
    final nextQty = current.qty + delta;

    setState(() {
      if (nextQty <= 0) {
        _items.removeAt(index);
      } else if (nextQty <= current.stock) {
        _items[index] = current.copyWith(qty: nextQty);
      } else {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(content: Text('Maksimal stok ${current.name}: ${current.stock}')),
          );
      }
    });
  }

  void _removeItem(int index) {
    if (index < 0 || index >= _items.length) return;
    setState(() => _items.removeAt(index));
  }

  Future<void> _checkout() async {
    final buyerId = _effectiveUserId;
    if (buyerId.isEmpty) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Silakan login atau lengkapi profil akun terlebih dahulu.'),
          ),
        );
      return;
    }

    if (_items.isEmpty) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Keranjang belanja masih kosong.')),
        );
      return;
    }

    setState(() => _isCheckingOut = true);
    try {
      final firstShopId = _items.first.shopId;
      if (firstShopId.isEmpty) {
        throw Exception('Data toko (shopId) pada item keranjang belum valid.');
      }

      final orderRef = _db.child('orders').push();
      await orderRef.set({
        'orderId': orderRef.key,
        'shopId': firstShopId,
        'buyerId': buyerId,
        'status': 'pending',
        'totalAmount': _totalAmount,
        'totalQty': _totalQty,
        'createdAt': ServerValue.timestamp,
        'items': {
          for (final item in _items)
            item.id: {
              'productId': item.id,
              'shopId': item.shopId,
              'name': item.name,
              'price': item.price,
              'qty': item.qty,
              'subtotal': item.subtotal,
            },
        },
      });

      if (!mounted) return;
      setState(() => _items.clear());
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Pesanan berhasil dibuat dan menunggu diproses.'),
          ),
        );
    } catch (e, stack) {
      final isPermissionDenied =
          e.toString().toLowerCase().contains('permission-denied');
      await reportAppError(
        crashlytics: crashlyticsService,
        rtdb: crashReportRtdbService,
        appKey: _appKey,
        appTitle: _appTitle,
        packageName: _packageName,
        error: e,
        stackTrace: stack,
        reason: isPermissionDenied
            ? 'rtdb_permission_denied_checkout_order'
            : 'rtdb_checkout_order_failed',
        information: [
          'screen: ShopCartScreen',
          'buyerId: $buyerId',
          'itemCount: ${_items.length}',
          'totalAmount: $_totalAmount',
        ],
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('Gagal memproses pesanan: $e')),
        );
    } finally {
      if (mounted) {
        setState(() => _isCheckingOut = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final buyerId = _effectiveUserId;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Keranjang • Shop Sphere'),
      ),
      body: _items.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.shopping_cart_outlined, size: 56),
                    const SizedBox(height: 12),
                    const Text(
                      'Keranjang belanja masih kosong',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      buyerId.isEmpty
                          ? 'Akun belum terhubung ke profil pengguna.'
                          : 'Pilih produk dari Katalog atau Jelajah untuk mulai belanja.',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
              itemCount: _items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final item = _items[index];
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                item.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                            IconButton(
                              onPressed: () => _removeItem(index),
                              icon: const Icon(Icons.delete_outline),
                              tooltip: 'Hapus item',
                            ),
                          ],
                        ),
                        if (item.shopName.isNotEmpty)
                          Text(
                            'Toko: ${item.shopName}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        const SizedBox(height: 4),
                        Text(
                          _formatCurrency(item.price),
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                IconButton.outlined(
                                  onPressed: _isCheckingOut
                                      ? null
                                      : () => _updateQty(index, -1),
                                  icon: const Icon(Icons.remove, size: 18),
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                  child: Text(
                                    '${item.qty}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15,
                                    ),
                                  ),
                                ),
                                IconButton.outlined(
                                  onPressed: _isCheckingOut
                                      ? null
                                      : () => _updateQty(index, 1),
                                  icon: const Icon(Icons.add, size: 18),
                                ),
                              ],
                            ),
                            Text(
                              'Subtotal: ${_formatCurrency(item.subtotal)}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
      bottomNavigationBar: _items.isEmpty
          ? null
          : SafeArea(
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  boxShadow: const [
                    BoxShadow(
                      blurRadius: 8,
                      color: Colors.black12,
                      offset: Offset(0, -2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Total ($_totalQty item)'),
                          Text(
                            _formatCurrency(_totalAmount),
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    FilledButton.icon(
                      onPressed: _isCheckingOut ? null : _checkout,
                      icon: const Icon(Icons.shopping_bag_outlined),
                      label: Text(
                        _isCheckingOut ? 'Memproses...' : 'Buat Pesanan',
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}