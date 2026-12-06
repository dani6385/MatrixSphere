import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_ui/shared_ui.dart';
import 'package:shared_services/shared_services.dart';
import '../../../data/product_rtdb_datasource.dart';
import '../../../models/product_item_model.dart';

class ProductScreen extends StatefulWidget {
  final String sellerId;
  final ProductRtdbDatasource? datasource;

  const ProductScreen({super.key, required this.sellerId, this.datasource});

  @override
  State<ProductScreen> createState() => _ProductScreenState();
}

class _ProductScreenState extends State<ProductScreen> {
  static const int _maxProductImages = 5;

  late final ProductRtdbDatasource _datasource;
  final ImagePicker _imagePicker = ImagePicker();
  final ImgbbService _imgbbService = ImgbbService();
  final TextEditingController _searchController = TextEditingController();

  String _searchQuery = '';
  ProductItemModel? _selectedForEdit;
  String? _activeShopId;
  String? _shopError;
  bool _isLoadingShop = true;

  @override
  void initState() {
    super.initState();
    _datasource = widget.datasource ?? ProductRtdbDatasource();
    _loadShopId();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  String _formatCurrency(int amount) {
    final str = amount.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) buffer.write('.');
      buffer.write(str[i]);
    }
    return buffer.toString();
  }

  ProductItemModel? _findByCode(List<ProductItemModel> products, String code) {
    final target = code.trim().toLowerCase();
    for (final item in products) {
      if (item.code.trim().toLowerCase() == target ||
          item.id.trim().toLowerCase() == target) {
        return item;
      }
    }
    return null;
  }

  Future<void> _loadShopId() async {
    if (mounted) {
      setState(() {
        _isLoadingShop = true;
        _shopError = null;
      });
    }

    if (widget.sellerId.trim().isEmpty) {
      if (!mounted) return;
      setState(() {
        _isLoadingShop = false;
        _shopError = 'Seller ID kosong. Silakan login ulang.';
      });
      return;
    }

    try {
      final resolvedId = await _datasource.resolveOwnedShopId(
        sellerId: widget.sellerId.trim(),
      );
      if (!mounted) return;
      if (resolvedId == null || resolvedId.trim().isEmpty) {
        setState(() {
          _isLoadingShop = false;
          _activeShopId = null;
          _shopError =
              'Toko (shopId) untuk seller "${widget.sellerId}" belum ditemukan.';
        });
        return;
      }

      setState(() {
        _isLoadingShop = false;
        _activeShopId = resolvedId.trim();
        _shopError = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoadingShop = false;
        _shopError = 'Gagal memuat shopId: $e';
      });
      _showSnack('Gagal memuat shopId: $e');
    }
  }

  bool _ensureShopReady() {
    if (_isLoadingShop) {
      _showSnack('Sedang memuat data toko...');
      return false;
    }
    if (_activeShopId == null || _activeShopId!.isEmpty) {
      _showSnack(_shopError ?? 'Shop belum siap. Silakan coba lagi.');
      return false;
    }
    return true;
  }

  /// Alur Scan QR:
  /// - Jika belum ada -> buka form tambah barang dengan kode QR terisi
  /// - Jika sudah ada -> panggil barang ke mode edit & buka input penambahan jumlah
  Future<void> _onScanBarcodePressed(
    List<ProductItemModel> currentProducts,
  ) async {
    if (!_ensureShopReady()) return;

    final scannedCode = await Navigator.of(
      context,
    ).push<String>(MaterialPageRoute(builder: (_) => const BarcodeScanPage()));

    if (!mounted || scannedCode == null || scannedCode.trim().isEmpty) return;

    final existing = _findByCode(currentProducts, scannedCode);
    if (existing == null) {
      _showSnack('Kode "$scannedCode" belum terdaftar. Silakan tambah barang.');
      if (!mounted) return;
      await _openAddOrEditSheet(initialCode: scannedCode.trim());
    } else {
      setState(() => _selectedForEdit = existing);
      await _openAddQuantityDialog(existing);
    }
  }

  Future<void> _openAddQuantityDialog(ProductItemModel product) async {
    if (!_ensureShopReady()) return;

    final qtyController = TextEditingController(text: '1');
    final formKey = GlobalKey<FormState>();

    final addedQty = await showDialog<int>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Barang Ditemukan • Tambah Jumlah'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.name,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  'Kode QR: ${product.code} • Stok saat ini: ${product.stock}',
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: qtyController,
                  autofocus: true,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Jumlah Barang Masuk',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.add_box_outlined),
                  ),
                  validator: (value) {
                    final parsed = int.tryParse((value ?? '').trim());
                    if (parsed == null || parsed <= 0) {
                      return 'Masukkan jumlah lebih dari 0';
                    }
                    return null;
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Tutup'),
            ),
            TextButton(
              onPressed: () async {
                Navigator.pop(dialogContext);
                if (!mounted) return;
                await _openAddOrEditSheet(existingProduct: product);
              },
              child: const Text('Edit Detail'),
            ),
            FilledButton.icon(
              onPressed: () {
                if (formKey.currentState?.validate() ?? false) {
                  Navigator.pop(
                    dialogContext,
                    int.parse(qtyController.text.trim()),
                  );
                }
              },
              icon: const Icon(Icons.check),
              label: const Text('Simpan Jumlah'),
            ),
          ],
        );
      },
    );

    if (!mounted || addedQty == null || addedQty <= 0) return;

    try {
      await _datasource.addStockQuantity(
        product: product,
        additionalQty: addedQty,
      );
      if (!mounted) return;
      _showSnack(
        'Stok "${product.name}" ditambah +$addedQty (total: ${product.stock + addedQty}).',
      );
    } catch (e) {
      if (!mounted) return;
      _showSnack('Gagal menambah jumlah barang: $e');
    }
  }

  Future<void> _openAddOrEditSheet({
    ProductItemModel? existingProduct,
    String? initialCode,
  }) async {
    if (!_ensureShopReady()) return;

    final isEditing = existingProduct != null;
    final codeController = TextEditingController(
      text: existingProduct?.code ?? initialCode ?? '',
    );
    final nameController = TextEditingController(
      text: existingProduct?.name ?? '',
    );
    final priceController = TextEditingController(
      text: existingProduct != null ? existingProduct.price.toString() : '',
    );
    final stockController = TextEditingController(
      text: existingProduct != null ? existingProduct.stock.toString() : '0',
    );
    final formKey = GlobalKey<FormState>();

    final List<String> imageUrls = List<String>.from(
      existingProduct?.imageUrls.take(_maxProductImages) ?? const [],
    );
    bool isUploadingImage = false;
    bool isSaving = false;

    Future<void> pickAndUploadImages(
      BuildContext sheetContext,
      StateSetter setSheetState,
    ) async {
      final remaining = _maxProductImages - imageUrls.length;
      if (remaining <= 0) {
        _showSnack('Maksimal $_maxProductImages gambar produk.');
        return;
      }

      final List<XFile> pickedFiles = await _imagePicker.pickMultiImage(
        imageQuality: 80,
      );
      if (pickedFiles.isEmpty) return;

      final selectedFiles = pickedFiles.take(remaining).toList();
      if (pickedFiles.length > remaining) {
        _showSnack(
          'Hanya $remaining gambar yang ditambahkan (batas maksimal $_maxProductImages gambar).',
        );
      }

      setSheetState(() => isUploadingImage = true);
      try {
        for (final file in selectedFiles) {
          final ImgbbUploadResult result = await _imgbbService.uploadFile(
            File(file.path),
          );
          final String uploadedUrl = result.displayUrl.isNotEmpty
              ? result.displayUrl
              : result.url;
          if (uploadedUrl.trim().isNotEmpty) {
            imageUrls.add(uploadedUrl.trim());
          }
        }
      } catch (e) {
        _showSnack('Gagal mengunggah gambar: $e');
      } finally {
        if (sheetContext.mounted) {
          setSheetState(() => isUploadingImage = false);
        }
      }
    }

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final isBusy = isUploadingImage || isSaving;

            return Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                16,
                16,
                MediaQuery.of(sheetContext).viewInsets.bottom + 16,
              ),
              child: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        isEditing ? 'Edit Barang' : 'Tambah Barang Baru',
                        style: Theme.of(sheetContext).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: codeController,
                        enabled: !isBusy,
                        decoration: const InputDecoration(
                          labelText: 'Kode QR / SKU',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.qr_code),
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Kode QR / SKU wajib diisi'
                            : null,
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: nameController,
                        enabled: !isBusy,
                        decoration: const InputDecoration(
                          labelText: 'Nama Barang',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.inventory_2_outlined),
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Nama barang wajib diisi'
                            : null,
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: priceController,
                              enabled: !isBusy,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Harga (Rp)',
                                border: OutlineInputBorder(),
                              ),
                              validator: (v) {
                                final p = int.tryParse((v ?? '').trim());
                                if (p == null || p < 0) {
                                  return 'Harga tidak valid';
                                }
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextFormField(
                              controller: stockController,
                              enabled: !isBusy,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Jumlah / Stok',
                                border: OutlineInputBorder(),
                              ),
                              validator: (v) {
                                final s = int.tryParse((v ?? '').trim());
                                if (s == null || s < 0) {
                                  return 'Stok tidak valid';
                                }
                                return null;
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Foto Produk (${imageUrls.length}/$_maxProductImages)',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          TextButton.icon(
                            onPressed:
                                isBusy || imageUrls.length >= _maxProductImages
                                ? null
                                : () => pickAndUploadImages(
                                    sheetContext,
                                    setSheetState,
                                  ),
                            icon: const Icon(
                              Icons.add_photo_alternate_outlined,
                            ),
                            label: const Text('Pilih Foto'),
                          ),
                        ],
                      ),
                      if (isBusy)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 8),
                          child: LinearProgressIndicator(),
                        ),
                      if (imageUrls.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        SizedBox(
                          height: 84,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: imageUrls.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: 8),
                            itemBuilder: (context, idx) {
                              final url = imageUrls[idx];
                              return Stack(
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: Image.network(
                                      url,
                                      width: 84,
                                      height: 84,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, _, _) => Container(
                                        width: 84,
                                        height: 84,
                                        color: Colors.grey.shade300,
                                        child: const Icon(Icons.broken_image),
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    top: 2,
                                    right: 2,
                                    child: InkWell(
                                      onTap: isBusy
                                          ? null
                                          : () => setSheetState(
                                              () => imageUrls.removeAt(idx),
                                            ),
                                      child: Container(
                                        decoration: const BoxDecoration(
                                          color: Colors.black54,
                                          shape: BoxShape.circle,
                                        ),
                                        padding: const EdgeInsets.all(2),
                                        child: const Icon(
                                          Icons.close,
                                          size: 16,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: isBusy
                            ? null
                            : () async {
                                if (!(formKey.currentState?.validate() ??
                                    false)) {
                                  return;
                                }

                                final shopId = _activeShopId;
                                if (shopId == null || shopId.isEmpty) {
                                  _showSnack(
                                    'Shop belum siap. Silakan coba lagi.',
                                  );
                                  return;
                                }

                                final model = ProductItemModel(
                                  id: existingProduct?.id ?? '',
                                  shopId: shopId,
                                  code: codeController.text.trim(),
                                  name: nameController.text.trim(),
                                  price: int.parse(priceController.text.trim()),
                                  stock: int.parse(stockController.text.trim()),
                                  imageUrls: imageUrls
                                      .take(_maxProductImages)
                                      .toList(),
                                );

                                setSheetState(() => isSaving = true);
                                try {
                                  if (isEditing) {
                                    await _datasource.updateProduct(model);
                                  } else {
                                    await _datasource.addProduct(model);
                                  }
                                  if (sheetContext.mounted) {
                                    Navigator.pop(sheetContext, true);
                                  }
                                } catch (e) {
                                  if (sheetContext.mounted) {
                                    setSheetState(() => isSaving = false);
                                  }
                                  if (!mounted) return;
                                  _showSnack('Gagal menyimpan barang: $e');
                                }
                              },
                        icon: const Icon(Icons.save_outlined),
                        label: Text(
                          isEditing ? 'Simpan Perubahan' : 'Simpan Barang',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    if (!mounted) return;
    if (saved == true) {
      setState(() => _selectedForEdit = null);
      _showSnack(
        isEditing
            ? 'Barang berhasil diperbarui.'
            : 'Barang berhasil ditambahkan.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomSafePadding = MediaQuery.of(context).padding.bottom + 88;
    final shopReady = !_isLoadingShop && _activeShopId != null && _activeShopId!.isNotEmpty;

    return StreamBuilder<List<ProductItemModel>>(
      stream: !shopReady
          ? null
          : _datasource.watchProductsByShop(_activeShopId!),
      builder: (context, snapshot) {
        final allProducts = snapshot.data ?? const <ProductItemModel>[];
        final q = _searchQuery.trim().toLowerCase();
        final filtered = q.isEmpty
            ? allProducts
            : allProducts.where((item) {
                return item.name.toLowerCase().contains(q) ||
                    item.code.toLowerCase().contains(q);
              }).toList();

        return Scaffold(
          appBar: AppBar(
            title: const Text('Kelola Barang'),
            actions: [
              IconButton(
                tooltip: 'Scan QR',
                onPressed: shopReady
                    ? () => _onScanBarcodePressed(allProducts)
                    : null,
                icon: const Icon(Icons.qr_code_scanner),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: shopReady ? () => _openAddOrEditSheet() : null,
            icon: const Icon(Icons.add),
            label: const Text('Tambah Barang'),
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _searchController,
                        onChanged: (val) => setState(() => _searchQuery = val),
                        decoration: InputDecoration(
                          hintText: 'Cari nama atau kode QR barang...',
                          prefixIcon: const Icon(Icons.search),
                          suffixIcon: _searchQuery.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.clear),
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() => _searchQuery = '');
                                  },
                                )
                              : null,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      height: 48,
                      child: FilledButton.tonalIcon(
                        onPressed: shopReady
                            ? () => _onScanBarcodePressed(allProducts)
                            : null,
                        icon: const Icon(Icons.qr_code_scanner),
                        label: const Text('Scan QR'),
                      ),
                    ),
                  ],
                ),
              ),
              if (_selectedForEdit != null)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 4,
                  ),
                  child: Card(
                    color: Theme.of(context).colorScheme.secondaryContainer,
                    child: ListTile(
                      dense: true,
                      leading: const Icon(Icons.edit_note),
                      title: Text('Dipanggil: ${_selectedForEdit!.name}'),
                      subtitle: Text('Kode QR: ${_selectedForEdit!.code}'),
                      trailing: TextButton(
                        onPressed: () => _openAddOrEditSheet(
                          existingProduct: _selectedForEdit,
                        ),
                        child: const Text('Edit'),
                      ),
                    ),
                  ),
                ),
              Expanded(
                child: _isLoadingShop
                    ? const Center(child: CircularProgressIndicator())
                    : _shopError != null
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    _shopError!,
                                    textAlign: TextAlign.center,
                                  ),
                                  const SizedBox(height: 12),
                                  FilledButton.icon(
                                    onPressed: _loadShopId,
                                    icon: const Icon(Icons.refresh),
                                    label: const Text('Coba Lagi'),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : snapshot.hasError
                            ? Center(
                                child: Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        'Gagal memuat barang: ${snapshot.error}',
                                        textAlign: TextAlign.center,
                                      ),
                                      const SizedBox(height: 12),
                                      FilledButton.icon(
                                        onPressed: _loadShopId,
                                        icon: const Icon(Icons.refresh),
                                        label: const Text('Muat Ulang'),
                                      ),
                                    ],
                                  ),
                                ),
                              )
                            : snapshot.connectionState ==
                                        ConnectionState.waiting &&
                                    allProducts.isEmpty
                                ? const Center(
                                    child: CircularProgressIndicator(),
                                  )
                                : filtered.isEmpty
                                    ? const Center(
                                        child: Text(
                                          'Belum ada barang. Tekan "Tambah Barang" atau "Scan QR".',
                                        ),
                                      )
                                    : ListView.separated(
                                        padding: EdgeInsets.fromLTRB(
                                          16,
                                          4,
                                          16,
                                          bottomSafePadding,
                                        ),
                                        itemCount: filtered.length,
                                        separatorBuilder: (_, _) =>
                                            const Divider(height: 1),
                                        itemBuilder: (context, index) {
                                          final item = filtered[index];
                                          final leadingThumb =
                                              item.imageUrls.isNotEmpty
                                                  ? ClipRRect(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            6,
                                                          ),
                                                      child: Image.network(
                                                        item.imageUrls.first,
                                                        width: 44,
                                                        height: 44,
                                                        fit: BoxFit.cover,
                                                        errorBuilder:
                                                            (_, _, _) =>
                                                                const Icon(
                                                          Icons
                                                              .inventory_2_outlined,
                                                        ),
                                                      ),
                                                    )
                                                  : const Icon(
                                                      Icons.inventory_2_outlined,
                                                    );

                                          return ListTile(
                                            leading: leadingThumb,
                                            title: Text(
                                              item.name,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                            subtitle: Text(
                                              'QR: ${item.code} • Stok: ${item.stock}',
                                            ),
                                            trailing: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Text(
                                                  'Rp ${_formatCurrency(item.price)}',
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                                const SizedBox(width: 4),
                                                IconButton(
                                                  tooltip: 'Tambah Jumlah',
                                                  icon: const Icon(
                                                    Icons.add_circle_outline,
                                                  ),
                                                  onPressed: () =>
                                                      _openAddQuantityDialog(
                                                        item,
                                                      ),
                                                ),
                                                IconButton(
                                                  tooltip: 'Edit Barang',
                                                  icon: const Icon(
                                                    Icons.edit_outlined,
                                                  ),
                                                  onPressed: () {
                                                    setState(
                                                      () => _selectedForEdit =
                                                          item,
                                                    );
                                                    _openAddOrEditSheet(
                                                      existingProduct: item,
                                                    );
                                                  },
                                                ),
                                              ],
                                            ),
                                          );
                                        },
                                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}