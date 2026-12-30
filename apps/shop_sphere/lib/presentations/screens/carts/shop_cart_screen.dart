// D:\matrixsphere\apps\shop_sphere\lib\presentations\screens\carts\shop_cart_screen.dart
import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';
//import 'package:go_router/go_router.dart';
import 'package:shared_services/shared_services.dart';
import 'package:shop_sphere/services/shop_cart_repository.dart';

import 'widgets/shop_appbar.dart';
import 'widgets/shop_body.dart';
import 'widgets/shop_cart_end_drawer.dart';
import 'widgets/shop_main_drawer.dart';

class _ScannedProductPayload {
  final String? shopId;
  final String productId;
  final String? name;
  final int? price;
  final String? imageUrl;

  const _ScannedProductPayload({
    this.shopId,
    required this.productId,
    this.name,
    this.price,
    this.imageUrl,
  });
}

_ScannedProductPayload? _parseProductQr(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return null;

  try {
    final decoded = jsonDecode(trimmed);
    if (decoded is Map) {
      final productId =
          (decoded['productId'] ?? decoded['id'] ?? decoded['sku'] ?? '')
              .toString()
              .trim();
      if (productId.isEmpty) return null;

      final shopId = (decoded['shopId'] ?? decoded['shop_id'] ?? '')
          .toString()
          .trim();
      final rawPrice = decoded['price'];
      final price = rawPrice is int
          ? rawPrice
          : int.tryParse(rawPrice?.toString() ?? '');

      return _ScannedProductPayload(
        shopId: shopId.isEmpty ? null : shopId,
        productId: productId,
        name: decoded['name']?.toString().trim(),
        price: price,
        imageUrl: (decoded['imageUrl'] ?? decoded['photoUrl'])
            ?.toString()
            .trim(),
      );
    }
  } catch (_) {
    // Bukan JSON: cek format "shopId:productId"
  }

  if (trimmed.contains(':')) {
    final parts = trimmed.split(':');
    if (parts.length >= 2) {
      final shopId = parts[0].trim();
      final productId = parts.sublist(1).join(':').trim();
      if (productId.isNotEmpty) {
        return _ScannedProductPayload(
          shopId: shopId.isEmpty ? null : shopId,
          productId: productId,
        );
      }
    }
  }

  return _ScannedProductPayload(productId: trimmed);
}

class ShopCartScreen extends StatefulWidget {
  const ShopCartScreen({super.key});

  @override
  State<ShopCartScreen> createState() => _ShopCartScreenState();
}

class _ShopCartScreenState extends State<ShopCartScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final ShopCartRepository _cartRepository = ShopCartRepository();

  bool _isLoading = false;
  String? _errorMessage;
  String _voucherCode = '';
  int _discountAmount = 0;
  int _shippingFee = 12000;
  String _selectedCourier = 'Reguler';
  String _sellerNote = '';

  List<ShopCartItem> _items = const [];

  @override
  void initState() {
    super.initState();
    UnifiedService.instance.setCurrentRoute('/cart');
    unawaited(
      UnifiedService.instance
          .logScreenView(
            appKey: MatrixAppSource.shopSphere.key,
            appLabel: MatrixAppSource.shopSphere.label,
            screenName: 'shop_cart_screen',
            screenClass: 'ShopCartScreen',
          )
          .catchError((_) {}),
    );
    unawaited(_reloadCart());
  }

  Future<void> _reloadCart() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final items = await _cartRepository.loadItems(
        shopUid: matrixSessionAuth.shopUid,
      );

      await Future<void>.delayed(const Duration(milliseconds: 150));
      if (!mounted) return;
      setState(() {
        _items = items;
        _isLoading = false;
      });
    } catch (e, stack) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Gagal memuat keranjang belanja.';
      });
      unawaited(
        UnifiedService.instance
            .logError(
              app: MatrixAppSource.shopSphere,
              message: 'Gagal memuat ShopCartScreen',
              error: e,
              stackTrace: stack,
            )
            .catchError((_) {}),
      );
    }
  }

  Future<void> _handleScanProductQr() async {
    if (_isLoading || !mounted) return;

    final activeShopId = (matrixSessionAuth.shopId ?? '').trim();
    if (activeShopId.isEmpty) {
      _showCartSnackBar(
        'Pilih atau masuk ke toko (shopId) terlebih dahulu sebelum scan QR.',
        isError: true,
      );
      return;
    }

    final rawPayload = await _showQrScanOrInputDialog(
      activeShopId: activeShopId,
    );
    if (rawPayload == null || rawPayload.trim().isEmpty || !mounted) return;

    final parsed = _parseProductQr(rawPayload);
    if (parsed == null) {
      _showCartSnackBar('Format QR produk tidak valid.', isError: true);
      return;
    }

    final scannedShopId = (parsed.shopId ?? '').trim();
    if (scannedShopId.isNotEmpty && scannedShopId != activeShopId) {
      _showCartSnackBar(
        'QR ini milik toko "$scannedShopId", bukan toko aktif "$activeShopId".',
        isError: true,
      );
      unawaited(
        UnifiedService.instance
            .logEvent(
              appKey: MatrixAppSource.shopSphere.key,
              appLabel: MatrixAppSource.shopSphere.label,
              eventName: 'cart_qr_shop_mismatch',
              params: <String, Object?>{
                'active_shop_id': activeShopId,
                'scanned_shop_id': scannedShopId,
                'product_id': parsed.productId,
              },
            )
            .catchError((_) {}),
      );
      return;
    }

    final productMap = await rtdbService.getProduct(
      shopId: activeShopId,
      productId: parsed.productId,
    );
    if (scannedShopId.isEmpty && productMap == null) {
      _showCartSnackBar(
        'Produk "${parsed.productId}" tidak ditemukan di toko $activeShopId.',
        isError: true,
      );
      return;
    }

    if (!mounted) return;

    final existingIndex = _items.indexWhere(
      (item) => item.id == parsed.productId,
    );

    setState(() {
      if (existingIndex >= 0) {
        final current = _items[existingIndex];
        final updated = current.copyWith(
          quantity: current.quantity + 1,
          selected: true,
        );
        final next = List<ShopCartItem>.from(_items);
        next[existingIndex] = updated;
        _items = next;
      } else {
        final resolvedName = (parsed.name?.isNotEmpty == true)
            ? parsed.name!
            : (productMap?['name'] ?? parsed.productId).toString();
        final rawPrice = parsed.price ?? productMap?['price'];
        final resolvedPrice = rawPrice is int
            ? rawPrice
            : int.tryParse(rawPrice?.toString() ?? '') ?? 0;

        _items = <ShopCartItem>[
          ..._items,
          ShopCartItem(
            id: parsed.productId,
            name: resolvedName,
            price: resolvedPrice,
            quantity: 1,
            selected: true,
          ),
        ];
      }
    });

    unawaited(
      UnifiedService.instance
          .logEvent(
            appKey: MatrixAppSource.shopSphere.key,
            appLabel: MatrixAppSource.shopSphere.label,
            eventName: 'cart_item_added_via_qr',
            params: <String, Object?>{
              'shop_id': activeShopId,
              'product_id': parsed.productId,
            },
          )
          .catchError((_) {}),
    );

    _showCartSnackBar(
      'Produk "${parsed.productId}" ditambahkan ke keranjang ($activeShopId).',
    );
  }

  Future<String?> _showQrScanOrInputDialog({
    required String activeShopId,
  }) async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Scan QR Produk'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Toko aktif: $activeShopId',
              style: Theme.of(dialogContext).textTheme.bodySmall,
            ),
            const SizedBox(height: 10),
            TextField(
              controller: controller,
              autofocus: true,
              decoration: InputDecoration(
                labelText: 'Payload QR / JSON / shopId:productId',
                hintText: '{"shopId":"$activeShopId","productId":"PRD_01"}',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(controller.text.trim()),
            child: const Text('Tambah'),
          ),
        ],
      ),
    );
    controller.dispose();
    return result;
  }

  void _showCartSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? Colors.red.shade700 : null,
        ),
      );
  }

  void _toggleSelect(String itemId) {
    setState(() {
      _items = _items
          .map(
            (item) => item.id == itemId
                ? item.copyWith(selected: !item.selected)
                : item,
          )
          .toList();
    });
  }

  void _toggleSelectAll(bool selectAll) {
    setState(() {
      _items = _items
          .map((item) => item.copyWith(selected: selectAll))
          .toList();
    });
  }

  void _updateQuantity(String itemId, int newQuantity) {
    if (newQuantity < 1) return;
    setState(() {
      _items = _items
          .map(
            (item) =>
                item.id == itemId ? item.copyWith(quantity: newQuantity) : item,
          )
          .toList();
    });
  }

  void _removeItem(String itemId) {
    setState(() {
      _items = _items.where((item) => item.id != itemId).toList();
    });
  }

  Future<void> _clearCart() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Kosongkan Keranjang'),
        content: const Text(
          'Hapus semua item dari keranjang belanja Shop Sphere?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Kosongkan'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      setState(() {
        _items = const [];
        _voucherCode = '';
        _discountAmount = 0;
      });
    }
  }

  void _applyVoucher(String code) {
    final normalized = code.trim().toUpperCase();
    final subtotal = _items
        .where((e) => e.selected)
        .fold<int>(0, (sum, e) => sum + e.subtotal);

    setState(() {
      _voucherCode = normalized;
      if (normalized.isEmpty) {
        _discountAmount = 0;
      } else if (normalized == 'SHOP10') {
        _discountAmount = (subtotal * 0.10).round();
      } else {
        _discountAmount = 0;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Voucher "$normalized" tidak berlaku.')),
        );
      }
    });
  }

  void _savePreferences({required String note, required String courier}) {
    setState(() {
      _sellerNote = note;
      _selectedCourier = courier;
      _shippingFee = switch (courier) {
        'Instant' => 25000,
        'Kargo' => 35000,
        _ => 12000,
      };
    });
  }

  void _handleCheckout() {
    final selectedItems = _items.where((e) => e.selected).toList();
    if (selectedItems.isEmpty) return;

    unawaited(
      UnifiedService.instance
          .logEvent(
            appKey: MatrixAppSource.shopSphere.key,
            appLabel: MatrixAppSource.shopSphere.label,
            eventName: 'checkout_initiated',
            params: <String, Object?>{
              'item_count': selectedItems.length,
              'courier': _selectedCourier,
              'has_voucher': _voucherCode.isNotEmpty,
            },
          )
          .catchError((_) {}),
    );

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Checkout ${selectedItems.length} item ($_selectedCourier) diproses.',
        ),
      ),
    );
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
    final selectedCount = _items.where((e) => e.selected).length;

    return Scaffold(
      key: _scaffoldKey,
      appBar: ShopCartAppBar(
        itemCount: selectedCount,
        hasItems: _items.isNotEmpty,
        onRefresh: _reloadCart,
        onClearCart: _clearCart,
        onOpenFilterDrawer: () => _scaffoldKey.currentState?.openEndDrawer(),
      ),
      drawer: ShopCartMainDrawer(
        userName: user?.displayName,
        userEmail: user?.email ?? matrixSessionAuth.activeUserEmail,
        shopUid: matrixSessionAuth.shopUid ?? user?.uid,
        shopId: matrixSessionAuth.shopId,
        onGoHome: () => AppNavigation.goToHome(context),
        onGoOrders: () => AppNavigation.pushToOrders(context),
        onGoAccount: () => AppNavigation.pushToUserProfile(context),
        onLogout: _handleLogout,
      ),
      endDrawer: ShopCartEndDrawer(
        initialNote: _sellerNote,
        initialVoucher: _voucherCode,
        selectedCourier: _selectedCourier,
        onScanQr: () => unawaited(_handleScanProductQr()),
        onApplyVoucher: _applyVoucher,
        onSavePreferences: _savePreferences,
        onReset: () {
          setState(() {
            _sellerNote = '';
            _voucherCode = '';
            _discountAmount = 0;
            _selectedCourier = 'Reguler';
            _shippingFee = 12000;
          });
        },
      ),
      body: ShopCartBody(
        items: _items,
        isLoading: _isLoading,
        errorMessage: _errorMessage,
        voucherCode: _voucherCode,
        discountAmount: _discountAmount,
        shippingFee: _shippingFee,
        onToggleSelect: _toggleSelect,
        onToggleSelectAll: _toggleSelectAll,
        onQuantityChanged: _updateQuantity,
        onRemoveItem: _removeItem,
        onBrowseCatalog: () => AppNavigation.goToHome(context),
        onCheckout: _handleCheckout,
      ),
    );
  }
}
