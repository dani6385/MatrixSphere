import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:seller_sphere/navigations/division_access.dart';
import 'package:seller_sphere/navigations/seller_role_guard.dart';
import 'package:shared_services/shared_services.dart';

import 'data/product_data.dart';
import 'widgets/product_appbar.dart';
import 'widgets/product_body.dart';

class ProductScreen extends StatefulWidget {
  /// Opsional: override `shopId`. Jika `null`, otomatis memakai
  /// `SellerRoleGuard.instance.session.shopId`.
  final String? shopId;

  const ProductScreen({super.key, this.shopId});

  @override
  State<ProductScreen> createState() => _ProductScreenState();
}

class _ProductScreenState extends State<ProductScreen> {
  List<SellerProductItem> _products = const <SellerProductItem>[];
  String _selectedCategory = 'Semua';
  ProductStatusFilter _selectedFilter = ProductStatusFilter.all;
  String _searchQuery = '';
  bool _isSearching = false;
  bool _isLoading = false;
  String? _errorMessage;
  String? _activeShopId;

  StreamSubscription<DatabaseEvent>? _productsSub;

  bool get _canManageProducts {
    final session = SellerRoleGuard.instance.session;
    return session.canAccessSellerSphere &&
        _activeShopId != null &&
        _activeShopId!.isNotEmpty &&
        session.hasDivision(SellerDivisionAccess.productManage);
  }

  @override
  void initState() {
    super.initState();
    SellerRoleGuard.instance.addListener(_handleGuardChanged);
    _syncShopIdAndListen();
  }

  @override
  void dispose() {
    SellerRoleGuard.instance.removeListener(_handleGuardChanged);
    _productsSub?.cancel();
    super.dispose();
  }

  void _handleGuardChanged() {
    if (!mounted) return;
    final nextShopId = _resolveShopId();
    if (nextShopId != _activeShopId) {
      _syncShopIdAndListen();
    } else {
      setState(() {});
    }
  }

  String? _resolveShopId() {
    final custom = widget.shopId?.trim();
    if (custom != null && custom.isNotEmpty) return custom;
    final fromGuard = SellerRoleGuard.instance.session.shopId?.trim();
    if (fromGuard != null && fromGuard.isNotEmpty) return fromGuard;
    return null;
  }

  void _syncShopIdAndListen() {
    _productsSub?.cancel();
    _productsSub = null;

    final nextShopId = _resolveShopId();
    _activeShopId = nextShopId;

    if (nextShopId == null || Firebase.apps.isEmpty) {
      if (mounted) {
        setState(() {
          _products = const <SellerProductItem>[];
          _isLoading = false;
          _errorMessage = null;
        });
      }
      return;
    }

    unawaited(_loadProducts());
    try {
      final path = RtdbService.productsPath(nextShopId);
      _productsSub = FirebaseDatabase.instance
          .ref(path)
          .onValue
          .listen((event) {
            _applySnapshotValue(event.snapshot.value, nextShopId);
          }, onError: (_) {});
    } catch (_) {
      // Abaikan bila listener gagal; refresh manual tetap tersedia.
    }
  }

  void _applySnapshotValue(Object? value, String shopId) {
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
      _isLoading = false;
      _errorMessage = null;
    });
  }

  Future<void> _loadProducts() async {
    final shopId = _activeShopId;
    if (shopId == null || Firebase.apps.isEmpty) return;

    if (mounted) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final map = await rtdbService.getMap(RtdbService.productsPath(shopId));
      _applySnapshotValue(map, shopId);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Gagal memuat produk RTDB: $e';
      });
    }
  }

  List<SellerProductItem> get _filteredProducts {
    final q = _searchQuery.trim().toLowerCase();
    return _products.where((p) {
      final matchCat =
          _selectedCategory == 'Semua' || p.category == _selectedCategory;
      final matchQuery =
          q.isEmpty ||
          p.name.toLowerCase().contains(q) ||
          p.sku.toLowerCase().contains(q);
      final matchFilter = switch (_selectedFilter) {
        ProductStatusFilter.all => true,
        ProductStatusFilter.active => p.isActive && !p.isDraft,
        ProductStatusFilter.voucherWifi => p.isMikrotikVoucher,
        ProductStatusFilter.lowStock => p.isLowStock,
        ProductStatusFilter.outOfStock => p.isOutOfStock,
        ProductStatusFilter.draft => p.isDraft,
      };
      return matchCat && matchQuery && matchFilter;
    }).toList();
  }

  Future<void> _openProductForm({SellerProductItem? existing}) async {
    final shopId = _activeShopId;
    if (!_canManageProducts || shopId == null) {
      _showSnack(
        'Hanya akun seller terverifikasi yang dapat mengelola produk.',
        isError: true,
      );
      return;
    }

    final saved = await showModalBottomSheet<SellerProductItem>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _ProductFormSheet(shopId: shopId, existing: existing),
    );

    if (saved == null || !mounted) return;

    try {
      await rtdbService.setProduct(
        shopId: shopId,
        productId: saved.id,
        productData: saved.toRtdbMap(isNew: existing == null),
      );
      _showSnack(
        existing == null
            ? 'Produk "${saved.name}" ditambahkan.'
            : 'Produk "${saved.name}" diperbarui.',
      );
    } catch (e) {
      _showSnack('Gagal menyimpan produk: $e', isError: true);
    }
  }

  Future<void> _toggleActive(SellerProductItem product, bool isActive) async {
    final shopId = _activeShopId;
    if (!_canManageProducts || shopId == null) return;

    try {
      await rtdbService.updateProduct(
        shopId: shopId,
        productId: product.id,
        updates: {
          'isActive': isActive,
          'isDraft': isActive ? false : product.isDraft,
          'updatedAt': ServerValue.timestamp,
        },
      );
    } catch (e) {
      _showSnack('Gagal memperbarui status produk: $e', isError: true);
    }
  }

  Future<void> _adjustStock(SellerProductItem product, int delta) async {
    final shopId = _activeShopId;
    if (!_canManageProducts || shopId == null) return;

    final nextStock = (product.stock + delta).clamp(0, 999999);
    try {
      await rtdbService.updateProduct(
        shopId: shopId,
        productId: product.id,
        updates: {
          'stock': nextStock,
          'isActive': nextStock == 0 ? false : product.isActive,
          'updatedAt': ServerValue.timestamp,
        },
      );
    } catch (e) {
      _showSnack('Gagal memperbarui stok: $e', isError: true);
    }
  }

  Future<void> _deleteProduct(SellerProductItem product) async {
    final shopId = _activeShopId;
    if (!_canManageProducts || shopId == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Produk?'),
        content: Text('Hapus "${product.name}" (${product.sku}) dari RTDB?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await FirebaseDatabase.instance
          .ref(RtdbService.productPath(shopId, product.id))
          .remove();
      _showSnack('Produk "${product.name}" dihapus.');
    } catch (e) {
      _showSnack('Gagal menghapus produk: $e', isError: true);
    }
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

  @override
  Widget build(BuildContext context) {
    final activeCount = _products.where((p) => p.isActive && !p.isDraft).length;

    return Scaffold(
      appBar: ProductAppBar(
        activeCount: activeCount,
        totalCount: _products.length,
        isSearching: _isSearching,
        canManageProducts: _canManageProducts,
        onToggleSearch: () {
          setState(() {
            _isSearching = !_isSearching;
            if (!_isSearching) _searchQuery = '';
          });
        },
        onAddProduct: () => _openProductForm(),
        onRefresh: _loadProducts,
      ),
      body: ProductBody(
        products: _filteredProducts,
        selectedCategory: _selectedCategory,
        selectedFilter: _selectedFilter,
        isSearching: _isSearching,
        isLoading: _isLoading,
        canManageProducts: _canManageProducts,
        shopId: _activeShopId,
        errorMessage: _errorMessage,
        onCategoryChanged: (cat) => setState(() => _selectedCategory = cat),
        onFilterChanged: (filter) => setState(() => _selectedFilter = filter),
        onSearchChanged: (q) => setState(() => _searchQuery = q),
        onAddProduct: () => _openProductForm(),
        onEditProduct: (item) => _openProductForm(existing: item),
        onDeleteProduct: _deleteProduct,
        onToggleActive: _toggleActive,
        onAdjustStock: _adjustStock,
        onRefresh: _loadProducts,
      ),
    );
  }
}

class _ProductFormSheet extends StatefulWidget {
  final String shopId;
  final SellerProductItem? existing;

  const _ProductFormSheet({
    required this.shopId,
    this.existing,
  });

  @override
  State<_ProductFormSheet> createState() => _ProductFormSheetState();
}

class _ProductFormSheetState extends State<_ProductFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _skuCtrl;
  late final TextEditingController _priceCtrl;
  late final TextEditingController _stockCtrl;
  late final TextEditingController _imageUrlCtrl;
  late String _category;
  late bool _isDraft;
  late bool _isVoucher;

  static final List<String> _formCategories =
      ProductData.categories.where((c) => c != 'Semua').toList();

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameCtrl = TextEditingController(text: e?.name ?? '');
    _skuCtrl = TextEditingController(text: e?.sku ?? '');
    _priceCtrl = TextEditingController(
      text: e != null ? e.price.toString() : '',
    );
    _stockCtrl = TextEditingController(
      text: e != null ? e.stock.toString() : '10',
    );
    _imageUrlCtrl = TextEditingController(text: e?.imageUrl ?? '');
    _category = (e != null && _formCategories.contains(e.category))
        ? e.category
        : _formCategories.first;
    _isDraft = e?.isDraft ?? false;
    _isVoucher = e?.isMikrotikVoucher ?? false;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _skuCtrl.dispose();
    _priceCtrl.dispose();
    _stockCtrl.dispose();
    _imageUrlCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final price = int.parse(_priceCtrl.text.replaceAll(RegExp(r'[^0-9]'), ''));
    final stock = int.parse(_stockCtrl.text.replaceAll(RegExp(r'[^0-9]'), ''));
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final id = widget.existing?.id ?? 'prd_$nowMs';
    final skuRaw = _skuCtrl.text.trim().toUpperCase();
    final sku = skuRaw.isEmpty ? 'SKU-$nowMs' : skuRaw;

    final result = SellerProductItem(
      id: id,
      shopId: widget.shopId,
      sku: sku,
      name: _nameCtrl.text.trim(),
      category: _category,
      price: price,
      stock: stock,
      sold: widget.existing?.sold ?? 0,
      isActive: !_isDraft && stock > 0,
      isDraft: _isDraft,
      imageUrl: _imageUrlCtrl.text.trim().isEmpty
          ? null
          : _imageUrlCtrl.text.trim(),
      productType: _isVoucher ? 'mikrotik_voucher' : 'general',
      allowOfflineDirect: _isVoucher
          ? true
          : (widget.existing?.allowOfflineDirect ?? false),
      redeemableInClientConnect: _isVoucher
          ? true
          : (widget.existing?.redeemableInClientConnect ?? false),
      mikrotikProfile: widget.existing?.mikrotikProfile,
      mikrotikDuration: widget.existing?.mikrotikDuration,
      mikrotikQuotaLabel: widget.existing?.mikrotikQuotaLabel,
      mikrotikSpeedLimit: widget.existing?.mikrotikSpeedLimit,
    );

    Navigator.pop(context, result);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        0,
        16,
        MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.existing == null ? 'Tambah Produk' : 'Edit Produk',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Nama Produk *',
                  border: OutlineInputBorder(),
                ),
                validator: (val) => (val == null || val.trim().isEmpty)
                    ? 'Nama produk wajib diisi.'
                    : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _skuCtrl,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                  labelText: 'SKU (opsional)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: _category,
                decoration: const InputDecoration(
                  labelText: 'Kategori',
                  border: OutlineInputBorder(),
                ),
                items: _formCategories
                    .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                    .toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _category = val);
                },
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _priceCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Harga (IDR) *',
                        border: OutlineInputBorder(),
                      ),
                      validator: (val) {
                        final n = int.tryParse(
                          (val ?? '').replaceAll(RegExp(r'[^0-9]'), ''),
                        );
                        if (n == null || n <= 0) return 'Harga > 0';
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _stockCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Stok *',
                        border: OutlineInputBorder(),
                      ),
                      validator: (val) {
                        final n = int.tryParse(
                          (val ?? '').replaceAll(RegExp(r'[^0-9]'), ''),
                        );
                        if (n == null || n < 0) return 'Stok valid';
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _imageUrlCtrl,
                decoration: const InputDecoration(
                  labelText: 'URL Gambar Produk (opsional)',
                  border: OutlineInputBorder(),
                ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Produk Voucher WiFi MikroTik'),
                value: _isVoucher,
                onChanged: (val) => setState(() => _isVoucher = val),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Simpan sebagai Draft'),
                value: _isDraft,
                onChanged: (val) => setState(() => _isDraft = val),
              ),
              const SizedBox(height: 10),
              FilledButton.icon(
                onPressed: _submit,
                icon: const Icon(Icons.save_outlined),
                label: const Text('Simpan Produk'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
