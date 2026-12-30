import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:matrix_sphere/presentations/features/chats/widgets/contact_picker_sheet.dart';
import 'package:seller_sphere/navigations/division_access.dart';
import 'package:seller_sphere/navigations/seller_role_guard.dart';
import 'package:seller_sphere/presentations/features/product/data/product_data.dart';
import 'package:seller_sphere/presentations/screens/transaction/data/transaction_data.dart';
import 'package:shared_services/shared_services.dart';
import 'package:shared_ui/shared_ui.dart';

class _PurchasedItemLine {
  final SellerProductItem product;
  final int quantity;

  const _PurchasedItemLine({required this.product, required this.quantity});

  int get subtotal => product.price * quantity;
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
  final String assignedWorkerUid;
  final String assignedWorkerName;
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
    this.assignedWorkerUid = '',
    this.assignedWorkerName = '',
    required this.totalAmount,
    required this.createdAtMs,
    required this.items,
  });

  bool get needsPreparation => status == 'pending' || status == 'preparing';

  int get totalQuantity => items.fold<int>(0, (sum, item) {
    final raw = item['quantity'];
    if (raw is int) return sum + raw;
    if (raw is num) return sum + raw.toInt();
    return sum + (int.tryParse('$raw') ?? 1);
  });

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
      buyerId: readStr(map['buyerId'], fallback: '-'),
      buyerName: readStr(map['buyerName'], fallback: 'Pembeli'),
      channel: readStr(map['channel'], fallback: 'online'),
      paymentMethod: readStr(map['paymentMethod'], fallback: 'Tunai'),
      status: readStr(map['status'], fallback: 'pending').toLowerCase(),
      note: readStr(map['note']),
      assignedWorkerUid: readStr(map['assignedWorkerUid']),
      assignedWorkerName: readStr(map['assignedWorkerName']),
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
  final UnifiedService _unifiedService = UnifiedService.instance;
  late final TabController _tabController;
  final TextEditingController _buyerUidCtrl = TextEditingController();
  final TextEditingController _buyerNameCtrl = TextEditingController();
  final TextEditingController _noteCtrl = TextEditingController();

  final Map<String, _PurchasedItemLine> _purchasedItems =
      <String, _PurchasedItemLine>{};
  List<SellerProductItem> _products = const <SellerProductItem>[];
  List<_SellerOrderRecord> _orders = const <_SellerOrderRecord>[];

  String _paymentMethod = 'Tunai';
  String _orderStatusFilter = 'semua';
  bool _isLoadingProducts = false;
  bool _isLoadingOrders = false;
  bool _isSubmittingOrder = false;
  bool _isResolvingScan = false;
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

  bool get _canOperatePos =>
      _canOperateSeller &&
      SellerRoleGuard.instance.hasDivision(SellerDivisionAccess.posTransaction);

  bool get _canHandleOrders =>
      _canOperateSeller &&
      SellerRoleGuard.instance.hasDivision(SellerDivisionAccess.orderHandle);

  bool get _canQuickAddProduct =>
      _canOperateSeller &&
      SellerRoleGuard.instance.hasDivision(SellerDivisionAccess.productManage);

  int get _totalKinds => _purchasedItems.length;

  int get _totalQuantity =>
      _purchasedItems.values.fold<int>(0, (sum, line) => sum + line.quantity);

  int get _totalAmount =>
      _purchasedItems.values.fold<int>(0, (sum, line) => sum + line.subtotal);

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
      items.sort(
        (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
      );
    }
    setState(() {
      _products = items;
      _isLoadingProducts = false;
      // Sinkronkan referensi produk & batas stok pada daftar barang.
      for (final key in _purchasedItems.keys.toList()) {
        final found = items.where((p) => p.id == key).firstOrNull;
        if (found == null || found.stock <= 0) {
          _purchasedItems.remove(key);
        } else {
          final currentQty = _purchasedItems[key]!.quantity;
          _purchasedItems[key] = _PurchasedItemLine(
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
    } catch (e, st) {
      unawaited(
        _unifiedService
            .logError(
              app: MatrixAppSource.sellerSphere,
              message: 'Gagal memuat data RTDB pada TransactionBody',
              error: e,
              stackTrace: st,
              extra: <String, dynamic>{'shopId': shopId},
            )
            .catchError((_) {}),
      );
      if (!mounted) return;
      setState(() {
        _isLoadingProducts = false;
        _isLoadingOrders = false;
        _errorMessage = 'Gagal memuat data RTDB: $e';
      });
    }
    await widget.onRefresh?.call();
  }

  Future<void> _scanProductQr() async {
    if (!_canOperateSeller) {
      _showSnack(
        'Login sebagai seller terverifikasi untuk memindai barang.',
        isError: true,
      );
      return;
    }
    if (_isSubmittingOrder || _isResolvingScan) return;

    final raw = await Navigator.of(
      context,
    ).push<String>(MaterialPageRoute(builder: (_) => const QrScanPage()));
    if (!mounted || raw == null || raw.trim().isEmpty) return;
    await _addProductFromQrPayload(raw);
  }

  Future<void> _showManualQrInputDialog() async {
    if (!_canOperateSeller) {
      _showSnack(
        'Login sebagai seller terverifikasi untuk menambah barang.',
        isError: true,
      );
      return;
    }
    if (_isSubmittingOrder || _isResolvingScan) return;

    final controller = TextEditingController();
    final raw = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Input Kode QR / SKU Barang'),
        content: TextField(
          controller: controller,
          autofocus: true,
          onSubmitted: (value) => Navigator.of(dialogContext).pop(value.trim()),
          decoration: InputDecoration(
            labelText: 'ID Produk / SKU / Payload QR',
            hintText: _activeShopId != null
                ? '${_activeShopId!}:PRD_01'
                : 'PRD_01',
            border: const OutlineInputBorder(),
          ),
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

    if (!mounted || raw == null || raw.trim().isEmpty) return;
    await _addProductFromQrPayload(raw);
  }

  Future<void> _addProductFromQrPayload(String rawPayload) async {
    final shopId = _activeShopId;
    if (shopId == null) return;

    final payload = parseScannedProductQr(rawPayload);
    if (payload == null) {
      _showSnack('Format QR barang tidak valid.', isError: true);
      return;
    }

    final scannedShopId = (payload.shopId ?? '').trim();
    if (scannedShopId.isNotEmpty && scannedShopId != shopId) {
      unawaited(
        _unifiedService
            .logEvent(
              appKey: MatrixAppSource.sellerSphere.key,
              appLabel: MatrixAppSource.sellerSphere.label,
              eventName: 'transaction_qr_shop_mismatch',
              params: <String, Object?>{
                'active_shop_id': shopId,
                'scanned_shop_id': scannedShopId,
                'product_id': payload.productId,
              },
            )
            .catchError((_) {}),
      );
      _showSnack(
        'QR ini milik toko "$scannedShopId", bukan toko aktif "$shopId".',
        isError: true,
      );
      return;
    }

    setState(() => _isResolvingScan = true);

    try {
      final code = payload.productId;
      final codeLower = code.toLowerCase();

      SellerProductItem? product =
          _products.where((p) => p.id == code).firstOrNull ??
          _products
              .where(
                (p) =>
                    p.id.toLowerCase() == codeLower ||
                    p.sku.toLowerCase() == codeLower,
              )
              .firstOrNull;

      if (product == null) {
        final remote = await rtdbService.getProduct(
          shopId: shopId,
          productId: code,
        );
        if (remote != null) {
          product = SellerProductItem.fromRtdbMap(
            id: code,
            fallbackShopId: shopId,
            map: remote,
          );
        }
      }

      if (!mounted) return;

      if (product == null) {
        unawaited(
          _unifiedService
              .logEvent(
                appKey: MatrixAppSource.sellerSphere.key,
                appLabel: MatrixAppSource.sellerSphere.label,
                eventName: 'transaction_product_not_found',
                params: <String, Object?>{'shop_id': shopId, 'sku': code},
              )
              .catchError((_) {}),
        );

        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                'Produk dengan SKU "$code" belum tersedia di toko $shopId.',
              ),
              backgroundColor: Theme.of(context).colorScheme.error,
              duration: const Duration(seconds: 6),
              action: SnackBarAction(
                label: 'Tambah Produk',
                textColor: Colors.white,
                onPressed: () => unawaited(
                  _showQuickAddProductDialog(sku: code, payload: payload),
                ),
              ),
            ),
          );
        return;
      }

      if (product.isDraft) {
        _showSnack(
          'Barang "${product.name}" masih berstatus draft.',
          isError: true,
        );
        return;
      }

      if (product.stock <= 0) {
        _showSnack('Stok "${product.name}" habis.', isError: true);
        return;
      }

      final existing = _purchasedItems[product.id];
      final nextQty = (existing?.quantity ?? 0) + 1;
      if (nextQty > product.stock) {
        _showSnack(
          'Maksimal stok tersedia untuk "${product.name}": ${product.stock}.',
          isError: true,
        );
        return;
      }

      setState(() {
        _purchasedItems[product!.id] = _PurchasedItemLine(
          product: product,
          quantity: nextQty,
        );
      });

      unawaited(
        _unifiedService
            .logEvent(
              appKey: MatrixAppSource.sellerSphere.key,
              appLabel: MatrixAppSource.sellerSphere.label,
              eventName: 'transaction_item_scanned',
              params: <String, Object?>{
                'shop_id': shopId,
                'product_id': product.id,
                'qty': nextQty,
                'total_qty': _totalQuantity,
              },
            )
            .catchError((_) {}),
      );

      _showSnack(
        '${product.name} ditambahkan ($nextQty pcs • Total $_totalQuantity barang).',
      );
    } catch (e, st) {
      unawaited(
        _unifiedService
            .logError(
              app: MatrixAppSource.sellerSphere,
              message: 'Gagal mencari barang dari QR pada TransactionBody',
              error: e,
              stackTrace: st,
              extra: <String, dynamic>{'shopId': shopId},
            )
            .catchError((_) {}),
      );
      _showSnack('Gagal mencari barang dari QR: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isResolvingScan = false);
    }
  }

  Future<void> _showQuickAddProductDialog({
    required String sku,
    required ScannedProductQr payload,
  }) async {
    final shopId = _activeShopId;
    if (!_canQuickAddProduct || shopId == null || !mounted) {
      if (mounted && _canOperateSeller) {
        _showSnack(
          'Akses ditolak: memerlukan '
          '${SellerDivisionAccess.labelOf(SellerDivisionAccess.productManage)}.',
          isError: true,
        );
      }
      return;
    }

    final categories = ProductData.categories
        .where((c) => c != 'Semua')
        .toList();
    final formKey = GlobalKey<FormState>();
    final skuCtrl = TextEditingController(text: sku.trim());
    final nameCtrl = TextEditingController(text: payload.name?.trim() ?? '');
    final priceCtrl = TextEditingController(
      text: payload.price != null ? '${payload.price}' : '',
    );
    final stockCtrl = TextEditingController(text: '10');
    String selectedCategory = categories.contains('Elektronik')
        ? 'Elektronik'
        : categories.first;

    final newProduct = await showDialog<SellerProductItem>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Tambah Produk Baru'),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: skuCtrl,
                    decoration: const InputDecoration(
                      labelText: 'SKU / Kode Produk *',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'SKU wajib diisi'
                        : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: nameCtrl,
                    autofocus: nameCtrl.text.trim().isEmpty,
                    decoration: const InputDecoration(
                      labelText: 'Nama Produk *',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Nama produk wajib diisi'
                        : null,
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: selectedCategory,
                    decoration: const InputDecoration(
                      labelText: 'Kategori',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    items: categories
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setDialogState(() => selectedCategory = value);
                      }
                    },
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: priceCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Harga (Rp) *',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                          validator: (v) {
                            final parsed = int.tryParse((v ?? '').trim());
                            if (parsed == null || parsed < 0) {
                              return 'Harga tidak valid';
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: stockCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Stok *',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                          validator: (v) {
                            final parsed = int.tryParse((v ?? '').trim());
                            if (parsed == null || parsed < 1) {
                              return 'Min. 1';
                            }
                            return null;
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () {
                if (!(formKey.currentState?.validate() ?? false)) return;
                final cleanSku = skuCtrl.text.trim();
                final safeKey = cleanSku
                    .replaceAll(RegExp(r'[.#$\[\]/\s]+'), '_')
                    .replaceAll(RegExp(r'^_+|_+$'), '');
                final productId = safeKey.isNotEmpty
                    ? safeKey
                    : 'PRD-${DateTime.now().millisecondsSinceEpoch}';
                final isVoucher = selectedCategory == 'Voucher WiFi';

                Navigator.of(dialogContext).pop(
                  SellerProductItem(
                    id: productId,
                    shopId: shopId,
                    sku: cleanSku,
                    name: nameCtrl.text.trim(),
                    category: selectedCategory,
                    price: int.parse(priceCtrl.text.trim()),
                    stock: int.parse(stockCtrl.text.trim()),
                    isActive: true,
                    isDraft: false,
                    imageUrl: payload.imageUrl,
                    productType: isVoucher ? 'mikrotik_voucher' : 'general',
                  ),
                );
              },
              child: const Text('Simpan & Tambah'),
            ),
          ],
        ),
      ),
    );

    skuCtrl.dispose();
    nameCtrl.dispose();
    priceCtrl.dispose();
    stockCtrl.dispose();

    if (newProduct == null || !mounted) return;

    try {
      await rtdbService.setProduct(
        shopId: shopId,
        productId: newProduct.id,
        productData: newProduct.toRtdbMap(isNew: true),
      );

      if (!mounted) return;
      setState(() {
        final nextProducts = <SellerProductItem>[
          ..._products.where((p) => p.id != newProduct.id),
          newProduct,
        ]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
        _products = nextProducts;
        _purchasedItems[newProduct.id] = _PurchasedItemLine(
          product: newProduct,
          quantity: 1,
        );
      });

      unawaited(
        _unifiedService
            .logEdit(
              app: MatrixAppSource.sellerSphere,
              entity: 'products',
              targetId: newProduct.id,
              summary: 'Tambah produk baru via transaksi (${newProduct.sku})',
              changes: <String, dynamic>{
                'shopId': shopId,
                'sku': newProduct.sku,
                'name': newProduct.name,
                'category': newProduct.category,
                'price': newProduct.price,
                'stock': newProduct.stock,
              },
            )
            .catchError((_) {}),
      );
      unawaited(
        _unifiedService
            .logEvent(
              appKey: MatrixAppSource.sellerSphere.key,
              appLabel: MatrixAppSource.sellerSphere.label,
              eventName: 'transaction_quick_product_created',
              params: <String, Object?>{
                'shop_id': shopId,
                'product_id': newProduct.id,
                'sku': newProduct.sku,
              },
            )
            .catchError((_) {}),
      );

      _showSnack(
        'Produk "${newProduct.name}" (${newProduct.sku}) disimpan & '
        'ditambahkan ke daftar pembelian.',
      );
    } catch (e, st) {
      unawaited(
        _unifiedService
            .logError(
              app: MatrixAppSource.sellerSphere,
              message: 'Gagal menambah produk dari SKU transaksi',
              error: e,
              stackTrace: st,
              extra: <String, dynamic>{'shopId': shopId, 'sku': newProduct.sku},
            )
            .catchError((_) {}),
      );
      _showSnack('Gagal menambahkan produk: $e', isError: true);
    }
  }

  String get _currentActorUid =>
      FirebaseAuth.instance.currentUser?.uid.trim() ?? '';

  String get _currentActorName {
    final user = FirebaseAuth.instance.currentUser;
    final display = user?.displayName?.trim() ?? '';
    if (display.isNotEmpty) return display;
    return SellerRoleGuard.instance.session.sellerCompanyName
                ?.trim()
                .isNotEmpty ==
            true
        ? SellerRoleGuard.instance.session.sellerCompanyName!.trim()
        : 'Seller';
  }

  List<SavedContact> get _orderBuyerContacts {
    final byUid = <String, SavedContact>{};
    for (final order in _orders) {
      final uid = order.buyerId.trim();
      if (uid.isEmpty || uid == '-' || uid == _currentActorUid) continue;
      byUid.putIfAbsent(
        uid,
        () => SavedContact(
          uid: uid,
          name: order.buyerName,
          updatedAt: order.createdAtMs,
          source: 'order',
        ),
      );
    }
    return byUid.values.toList();
  }

  Future<void> _openChatWithBuyer(
    String uid,
    String? name, {
    String? orderId,
    String? assignedWorkerUid,
    String? assignedWorkerName,
  }) async {
    final ownerUid = _currentActorUid;
    final targetUid = uid.trim();
    if (ownerUid.isEmpty) {
      _showSnack('Silakan login terlebih dahulu.', isError: true);
      return;
    }
    if (targetUid.isEmpty || targetUid == '-') {
      _showSnack(
        'Isi atau pilih Buyer UID terlebih dahulu untuk chat.',
        isError: true,
      );
      return;
    }
    final shopId = _activeShopId?.trim() ?? '';
    unawaited(
      _unifiedService
          .logEvent(
            appKey: MatrixAppSource.sellerSphere.key,
            appLabel: MatrixAppSource.sellerSphere.label,
            eventName: 'transaction_chat_opened',
            params: <String, Object?>{
              'shop_id': shopId.isNotEmpty ? shopId : '-',
              'order_id': orderId ?? '-',
              'peer_uid': targetUid,
              'chat_type': shopId.isNotEmpty ? 'shop_order' : 'direct',
            },
          )
          .catchError((_) {}),
    );
    if (shopId.isNotEmpty) {
      await openShopOrderChat(
        context,
        currentUserId: ownerUid,
        currentUserName: _currentActorName,
        shopId: shopId,
        buyerUid: targetUid,
        buyerName: (name != null && name.trim().isNotEmpty)
            ? name.trim()
            : null,
        orderId: orderId,
        assignedWorkerUid: assignedWorkerUid ?? ownerUid,
        assignedWorkerName: assignedWorkerName ?? _currentActorName,
      );
      return;
    }
    await openDirectChat(
      context,
      currentUserId: ownerUid,
      currentUserName: _currentActorName,
      peerId: targetUid,
      peerName: (name != null && name.trim().isNotEmpty) ? name.trim() : null,
    );
  }

  void _changeItemQty(SellerProductItem product, int delta) {
    if (!_canOperateSeller) {
      _showSnack(
        'Login sebagai seller terverifikasi untuk mengubah daftar barang.',
        isError: true,
      );
      return;
    }

    setState(() {
      final existing = _purchasedItems[product.id];
      final nextQty = (existing?.quantity ?? 0) + delta;
      if (nextQty <= 0) {
        _purchasedItems.remove(product.id);
      } else if (nextQty > product.stock) {
        _showSnack('Maksimal stok tersedia: ${product.stock}.');
      } else {
        _purchasedItems[product.id] = _PurchasedItemLine(
          product: product,
          quantity: nextQty,
        );
      }
    });
  }

  Future<void> _promptBuyerDataDialog() async {
    if (!_canOperatePos || !mounted) return;

    final uidCtrl = TextEditingController(text: _buyerUidCtrl.text.trim());
    final nameCtrl = TextEditingController(text: _buyerNameCtrl.text.trim());
    final formKey = GlobalKey<FormState>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Masukkan Data Pembeli'),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: uidCtrl,
                    autofocus: uidCtrl.text.trim().isEmpty,
                    decoration: InputDecoration(
                      labelText: 'Buyer UID *',
                      hintText: 'Masukkan atau scan QR UID pembeli',
                      prefixIcon: const Icon(Icons.person_outline),
                      suffixIcon: IconButton(
                        tooltip: 'Scan QR UID Pembeli',
                        onPressed: () async {
                          final raw = await Navigator.of(context).push<String>(
                            MaterialPageRoute(
                              builder: (_) => const QrScanPage(),
                            ),
                          );
                          if (raw == null || raw.trim().isEmpty) return;
                          final parsed = parseUserQrPayload(raw);
                          if (parsed == null) return;
                          unawaited(
                            _unifiedService
                                .logEvent(
                                  appKey: MatrixAppSource.sellerSphere.key,
                                  appLabel: MatrixAppSource.sellerSphere.label,
                                  eventName: 'transaction_buyer_qr_scanned',
                                  params: <String, Object?>{
                                    'shop_id': _activeShopId ?? '-',
                                    'buyer_uid': parsed.uid,
                                  },
                                )
                                .catchError((_) {}),
                          );
                          setDialogState(() {
                            uidCtrl.text = parsed.uid;
                            if (parsed.name != null &&
                                nameCtrl.text.trim().isEmpty) {
                              nameCtrl.text = parsed.name!;
                            }
                          });
                        },
                        icon: const Icon(Icons.qr_code_scanner_rounded),
                      ),
                      border: const OutlineInputBorder(),
                      isDense: true,
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Buyer UID wajib diisi'
                        : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Nama Pembeli (opsional)',
                      prefixIcon: Icon(Icons.badge_outlined),
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final ownerUid = _currentActorUid;
                      if (ownerUid.isEmpty) return;
                      final selected = await ContactPickerSheet.show(
                        context,
                        ownerUid: ownerUid,
                        title: 'Kontak Pembeli',
                        selectButtonLabel: 'Pilih Pembeli',
                        extraContacts: _orderBuyerContacts,
                        showChatAction: true,
                        onChatContact: (contact) => unawaited(
                          _openChatWithBuyer(contact.uid, contact.displayName),
                        ),
                      );
                      if (selected == null) return;
                      setDialogState(() {
                        uidCtrl.text = selected.uid;
                        if (selected.name.trim().isNotEmpty) {
                          nameCtrl.text = selected.name.trim();
                        }
                      });
                    },
                    icon: const Icon(Icons.contacts_outlined, size: 18),
                    label: const Text('Pilih dari Kontak Pembeli'),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () {
                if (!(formKey.currentState?.validate() ?? false)) return;
                Navigator.of(dialogContext).pop(true);
              },
              child: const Text('Simpan & Bayar'),
            ),
          ],
        ),
      ),
    );

    final nextUid = uidCtrl.text.trim();
    final nextName = nameCtrl.text.trim();
    uidCtrl.dispose();
    nameCtrl.dispose();

    if (confirmed != true || nextUid.isEmpty || !mounted) return;

    setState(() {
      _buyerUidCtrl.text = nextUid;
      _buyerNameCtrl.text = nextName;
    });

    unawaited(
      _unifiedService
          .logEvent(
            appKey: MatrixAppSource.sellerSphere.key,
            appLabel: MatrixAppSource.sellerSphere.label,
            eventName: 'transaction_buyer_data_entered',
            params: <String, Object?>{
              'shop_id': _activeShopId ?? '-',
              'buyer_uid': nextUid,
              'has_buyer_name': nextName.isNotEmpty,
            },
          )
          .catchError((_) {}),
    );

    await _submitOrder();
  }

  Future<void> _submitOrder() async {
    final shopId = _activeShopId;
    if (!_canOperatePos || shopId == null) {
      _showSnack(
        !_canOperateSeller
            ? 'Hanya seller terverifikasi yang dapat menyimpan transaksi.'
            : 'Akses ditolak: memerlukan '
                  '${SellerDivisionAccess.labelOf(SellerDivisionAccess.posTransaction)}.',
        isError: true,
      );
      return;
    }
    if (_purchasedItems.isEmpty) {
      _showSnack('Scan minimal 1 barang terlebih dahulu.', isError: true);
      return;
    }

    final buyerUid = _buyerUidCtrl.text.trim();
    if (buyerUid.isEmpty) {
      unawaited(
        _unifiedService
            .recordLog(
              app: MatrixAppSource.sellerSphere,
              level: TelemetryLogLevel.warning,
              message:
                  'Pembayaran ditunda: masukkan data pembeli terlebih dahulu.',
              extra: <String, dynamic>{
                'shopId': shopId,
                'itemKinds': _totalKinds,
                'totalQuantity': _totalQuantity,
                'totalAmount': _totalAmount,
                'paymentMethod': _paymentMethod,
              },
            )
            .catchError((_) {}),
      );
      unawaited(
        _unifiedService
            .logEvent(
              appKey: MatrixAppSource.sellerSphere.key,
              appLabel: MatrixAppSource.sellerSphere.label,
              eventName: 'transaction_buyer_data_required',
              params: <String, Object?>{
                'shop_id': shopId,
                'item_kinds': _totalKinds,
                'total_qty': _totalQuantity,
                'total_amount': _totalAmount,
                'payment_method': _paymentMethod,
              },
            )
            .catchError((_) {}),
      );
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: const Text('Masukkan data pembeli terlebih dahulu.'),
            backgroundColor: Theme.of(context).colorScheme.error,
            duration: const Duration(seconds: 6),
            action: SnackBarAction(
              label: 'Isi Data Pembeli',
              textColor: Colors.white,
              onPressed: () => unawaited(_promptBuyerDataDialog()),
            ),
          ),
        );
      return;
    }

    if (_isSubmittingOrder) return;
    setState(() => _isSubmittingOrder = true);

    final buyerName = _buyerNameCtrl.text.trim().isEmpty
        ? 'Pembeli'
        : _buyerNameCtrl.text.trim();
    final note = _noteCtrl.text.trim();
    final actorUid = FirebaseAuth.instance.currentUser?.uid.trim() ?? '';
    final orderId = 'ORD-${DateTime.now().millisecondsSinceEpoch}';

    final itemsMap = <String, Object?>{
      for (final line in _purchasedItems.values)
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
        'channel': 'direct',
        'paymentMethod': _paymentMethod,
        'status': 'preparing',
        'items': itemsMap,
        'totalQuantity': _totalQuantity,
        'totalAmount': _totalAmount,
        if (note.isNotEmpty) 'note': note,
        if (actorUid.isNotEmpty) ...{
          'createdByUid': actorUid,
          'assignedWorkerUid': actorUid,
          'assignedWorkerName': _currentActorName,
        },
        'createdAt': ServerValue.timestamp,
        'updatedAt': ServerValue.timestamp,
      });

      // 2. Kurangi stok & tambah terjual pada masing-masing produk.
      for (final line in _purchasedItems.values) {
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

      // 3. Simpan pembeli ke kontak lokal agar tidak perlu scan berulang.
      if (actorUid.isNotEmpty) {
        unawaited(
          SavedContactsService.instance.upsertContact(
            ownerUid: actorUid,
            contact: SavedContact(
              uid: buyerUid,
              name: buyerName == 'Pembeli' ? '' : buyerName,
              updatedAt: DateTime.now().millisecondsSinceEpoch,
            ),
          ),
        );
      }

      final createdTotalQty = _totalQuantity;
      final createdTotalAmount = _totalAmount;
      final createdItemKinds = _totalKinds;

      unawaited(
        _unifiedService
            .logEdit(
              app: MatrixAppSource.sellerSphere,
              entity: 'orders',
              targetId: orderId,
              summary:
                  'Buat transaksi langsung $orderId ($createdTotalQty barang)',
              changes: <String, dynamic>{
                'shopId': shopId,
                'buyerId': buyerUid,
                'channel': 'direct',
                'paymentMethod': _paymentMethod,
                'itemKinds': createdItemKinds,
                'totalQuantity': createdTotalQty,
                'totalAmount': createdTotalAmount,
              },
            )
            .catchError((_) {}),
      );
      unawaited(
        _unifiedService
            .logEvent(
              appKey: MatrixAppSource.sellerSphere.key,
              appLabel: MatrixAppSource.sellerSphere.label,
              eventName: 'transaction_order_created',
              params: <String, Object?>{
                'shop_id': shopId,
                'order_id': orderId,
                'buyer_uid': buyerUid,
                'payment_method': _paymentMethod,
                'total_qty': createdTotalQty,
                'total_amount': createdTotalAmount,
              },
            )
            .catchError((_) {}),
      );

      if (!mounted) return;
      setState(() {
        _purchasedItems.clear();
        _buyerUidCtrl.clear();
        _buyerNameCtrl.clear();
        _noteCtrl.clear();
        _isSubmittingOrder = false;
      });
      _showSnack('Transaksi $orderId berhasil disimpan & masuk antrean Order.');
      _tabController.animateTo(1);
    } catch (e, st) {
      unawaited(
        _unifiedService
            .logError(
              app: MatrixAppSource.sellerSphere,
              message: 'Gagal menyimpan transaksi pada TransactionBody',
              error: e,
              stackTrace: st,
              extra: <String, dynamic>{
                'shopId': shopId,
                'orderId': orderId,
                'buyerUid': buyerUid,
              },
            )
            .catchError((_) {}),
      );
      if (!mounted) return;
      setState(() => _isSubmittingOrder = false);
      _showSnack('Gagal menyimpan transaksi: $e', isError: true);
    }
  }

  Future<void> _updateOrderStatus(
    _SellerOrderRecord order,
    String nextStatus,
  ) async {
    final shopId = _activeShopId;
    if (!_canHandleOrders || shopId == null || _updatingOrderId != null) {
      if (_canOperateSeller && !_canHandleOrders && _updatingOrderId == null) {
        _showSnack(
          'Akses ditolak: memerlukan '
          '${SellerDivisionAccess.labelOf(SellerDivisionAccess.orderHandle)}.',
          isError: true,
        );
      }
      return;
    }

    setState(() => _updatingOrderId = order.orderId);
    final actorUid = FirebaseAuth.instance.currentUser?.uid.trim() ?? '';

    try {
      final updates = <String, Object?>{
        'status': nextStatus,
        'updatedAt': ServerValue.timestamp,
        if (actorUid.isNotEmpty) 'updatedByUid': actorUid,
      };
      if (nextStatus == 'preparing' &&
          order.assignedWorkerUid.isEmpty &&
          actorUid.isNotEmpty) {
        updates['assignedWorkerUid'] = actorUid;
        updates['assignedWorkerName'] = _currentActorName;
      }
      await rtdbService.updateData('orders/$shopId/${order.orderId}', updates);
      unawaited(
        _unifiedService
            .logEdit(
              app: MatrixAppSource.sellerSphere,
              entity: 'orders',
              targetId: order.orderId,
              summary: 'Ubah status order ${order.orderId} ke $nextStatus',
              changes: <String, dynamic>{
                'shopId': shopId,
                'previousStatus': order.status,
                'status': nextStatus,
              },
            )
            .catchError((_) {}),
      );
      unawaited(
        _unifiedService
            .logEvent(
              appKey: MatrixAppSource.sellerSphere.key,
              appLabel: MatrixAppSource.sellerSphere.label,
              eventName: 'transaction_order_status_updated',
              params: <String, Object?>{
                'shop_id': shopId,
                'order_id': order.orderId,
                'from_status': order.status,
                'to_status': nextStatus,
              },
            )
            .catchError((_) {}),
      );
      _showSnack(
        'Status ${order.orderId} diperbarui ke ${_orderStatusMeta(nextStatus).$1}.',
      );
    } catch (e, st) {
      unawaited(
        _unifiedService
            .logError(
              app: MatrixAppSource.sellerSphere,
              message: 'Gagal memperbarui status order pada TransactionBody',
              error: e,
              stackTrace: st,
              extra: <String, dynamic>{
                'shopId': shopId,
                'orderId': order.orderId,
                'nextStatus': nextStatus,
              },
            )
            .catchError((_) {}),
      );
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
                icon: const Icon(Icons.qr_code_scanner_rounded),
                text: _totalQuantity > 0
                    ? 'Transaksi ($_totalQuantity)'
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
            children: [_buildTransactionTab(context), _buildOrderTab(context)],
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
                    ? 'Kasir aktif • Toko: $_activeShopId'
                    : 'Mode lihat saja — login sebagai seller terverifikasi '
                          'untuk mencatat transaksi & memproses order.',
                style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryMetric(
    BuildContext context, {
    required String label,
    required String value,
    Color? valueColor,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: valueColor ?? scheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTransactionTab(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final lines = _purchasedItems.values.toList();
    final q = widget.searchQuery.trim().toLowerCase();
    final visibleLines = q.isEmpty
        ? lines
        : lines.where((line) {
            return line.product.name.toLowerCase().contains(q) ||
                line.product.sku.toLowerCase().contains(q) ||
                line.product.category.toLowerCase().contains(q);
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

          // Aksi Tambah Barang via Scan QR
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed:
                      (_canOperateSeller &&
                          !_isSubmittingOrder &&
                          !_isResolvingScan)
                      ? _scanProductQr
                      : null,
                  icon: _isResolvingScan
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.qr_code_scanner_rounded),
                  label: Text(
                    _isResolvingScan
                        ? 'Memproses QR...'
                        : 'Scan QR Tambah Barang',
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filledTonal(
                tooltip: 'Input Kode / SKU',
                onPressed:
                    (_canOperateSeller &&
                        !_isSubmittingOrder &&
                        !_isResolvingScan)
                    ? _showManualQrInputDialog
                    : null,
                icon: const Icon(Icons.keyboard_outlined),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Ringkasan Total Barang Dibeli
          Card(
            elevation: 0,
            color: scheme.primaryContainer.withValues(alpha: 0.45),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(color: scheme.primary.withValues(alpha: 0.3)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  _buildSummaryMetric(
                    context,
                    label: 'Jenis Barang',
                    value: '$_totalKinds jenis',
                  ),
                  _buildSummaryMetric(
                    context,
                    label: 'Jumlah Dibeli',
                    value: '$_totalQuantity pcs',
                  ),
                  _buildSummaryMetric(
                    context,
                    label: 'Total Harga',
                    value: ProductData.formatRupiah(_totalAmount),
                    valueColor: scheme.primary,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Header Daftar Barang Dibeli
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Daftar Barang Dibeli',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (_purchasedItems.isNotEmpty)
                TextButton.icon(
                  onPressed: _isSubmittingOrder
                      ? null
                      : () => setState(() => _purchasedItems.clear()),
                  icon: const Icon(Icons.delete_sweep_outlined, size: 18),
                  label: const Text('Kosongkan'),
                ),
            ],
          ),
          const SizedBox(height: 6),

          if (_isLoadingProducts && _purchasedItems.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (lines.isEmpty)
            Card(
              elevation: 0,
              color: scheme.surfaceContainerHighest.withValues(alpha: 0.45),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 28,
                ),
                child: Column(
                  children: [
                    Icon(
                      Icons.qr_code_2_rounded,
                      size: 48,
                      color: scheme.onSurfaceVariant.withValues(alpha: 0.7),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Belum ada barang yang ditambahkan.',
                      style: theme.textTheme.titleSmall,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Ketuk "Scan QR Tambah Barang" untuk memasukkan barang '
                      'ke daftar pembelian.',
                      style: TextStyle(
                        fontSize: 12,
                        color: scheme.onSurfaceVariant,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            )
          else if (visibleLines.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 28),
              child: Center(
                child: Text('Barang tidak cocok dengan kata kunci pencarian.'),
              ),
            )
          else
            ...visibleLines.map((line) {
              final product = line.product;
              return Card(
                elevation: 0.5,
                margin: const EdgeInsets.only(bottom: 8),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: scheme.primary.withValues(
                              alpha: 0.12,
                            ),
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
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  '${ProductData.formatRupiah(product.price)}/pcs'
                                  '${product.sku.isNotEmpty ? ' • SKU: ${product.sku}' : ''}'
                                  ' • Stok: ${product.stock}',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Hapus barang',
                            visualDensity: VisualDensity.compact,
                            onPressed: _isSubmittingOrder
                                ? null
                                : () => setState(
                                    () => _purchasedItems.remove(product.id),
                                  ),
                            icon: Icon(
                              Icons.delete_outline,
                              color: scheme.error,
                              size: 20,
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                onPressed: _isSubmittingOrder
                                    ? null
                                    : () => _changeItemQty(product, -1),
                                icon: const Icon(Icons.remove_circle_outline),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                ),
                                child: Text(
                                  '${line.quantity} pcs',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                onPressed:
                                    (!_isSubmittingOrder &&
                                        line.quantity < product.stock)
                                    ? () => _changeItemQty(product, 1)
                                    : null,
                                icon: const Icon(Icons.add_circle_outline),
                              ),
                            ],
                          ),
                          Text(
                            ProductData.formatRupiah(line.subtotal),
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14.5,
                              color: scheme.primary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            }),

          if (_purchasedItems.isNotEmpty) ...[
            const SizedBox(height: 12),
            Card(
              elevation: 0.5,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Metode Pembayaran',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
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
                        Text(
                          'Total ($_totalQuantity barang)',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          ProductData.formatRupiah(_totalAmount),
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
                      onPressed: _isSubmittingOrder ? null : _submitOrder,
                      icon: _isSubmittingOrder
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.check_circle_outline),
                      label: Text(
                        _isSubmittingOrder
                            ? 'Menyimpan Transaksi...'
                            : 'Simpan Transaksi',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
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
              children:
                  const [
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
              final isOnline = order.channel.toLowerCase() == 'online';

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
                              isOnline ? 'Online' : 'Langsung',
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
                        '${order.paymentMethod} • ${order.totalQuantity} barang • '
                        '${_formatOrderTime(order.createdAtMs)}',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      if (order.assignedWorkerUid.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(
                            'Diambil oleh: '
                            '${order.assignedWorkerName.isNotEmpty ? order.assignedWorkerName : order.assignedWorkerUid}',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: scheme.primary,
                            ),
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
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          Text(
                            ProductData.formatRupiah(order.totalAmount),
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                              color: scheme.primary,
                            ),
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (order.buyerId.isNotEmpty &&
                                  order.buyerId != '-')
                                Builder(
                                  builder: (context) {
                                    final isAssignedToMe =
                                        order.assignedWorkerUid ==
                                        _currentActorUid;
                                    final hasOtherWorker =
                                        order.assignedWorkerUid.isNotEmpty &&
                                        !isAssignedToMe;
                                    return IconButton.outlined(
                                      tooltip: hasOtherWorker
                                          ? 'Pantau Chat'
                                          : 'Chat Pembeli',
                                      visualDensity: VisualDensity.compact,
                                      onPressed: () => unawaited(
                                        _openChatWithBuyer(
                                          order.buyerId,
                                          order.buyerName,
                                          orderId: order.orderId,
                                          assignedWorkerUid:
                                              order.assignedWorkerUid.isNotEmpty
                                              ? order.assignedWorkerUid
                                              : null,
                                          assignedWorkerName:
                                              order
                                                  .assignedWorkerName
                                                  .isNotEmpty
                                              ? order.assignedWorkerName
                                              : null,
                                        ),
                                      ),
                                      icon: Icon(
                                        hasOtherWorker
                                            ? Icons.visibility_outlined
                                            : Icons.chat_bubble_outline_rounded,
                                        size: 18,
                                      ),
                                    );
                                  },
                                ),
                              if (_canOperateSeller &&
                                  order.status != 'completed' &&
                                  order.status != 'cancelled') ...[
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
