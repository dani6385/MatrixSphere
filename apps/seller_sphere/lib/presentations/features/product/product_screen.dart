import 'package:flutter/material.dart';
import '../../../data/product_rtdb_datasource.dart';
import '../../../models/product_item_model.dart';

class ProductScreen extends StatefulWidget {
  final String sellerId;
  final ProductRtdbDatasource? datasource;

  const ProductScreen({
    super.key,
    required this.sellerId,
    this.datasource,
  });

  @override
  State<ProductScreen> createState() => _ProductScreenState();
}

class _ProductScreenState extends State<ProductScreen> {
  late final ProductRtdbDatasource _datasource;
  final TextEditingController _searchController = TextEditingController();

  String _searchQuery = '';
  ProductItemModel? _selectedForEdit;

  @override
  void initState() {
    super.initState();
    _datasource = widget.datasource ?? ProductRtdbDatasource();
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

  /// Alur Scan QR:
  /// - Jika belum ada -> buka form tambah barang dengan kode QR terisi
  /// - Jika sudah ada -> panggil barang ke mode edit & buka input penambahan jumlah
  Future<void> _onScanQrPressed(List<ProductItemModel> currentProducts) async {
    final qrController = TextEditingController();
    final scannedCode = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Scan QR / Barcode Barang'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Scan QR barang atau masukkan kode QR/SKU:',
                style: TextStyle(fontSize: 13),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: qrController,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Kode QR / SKU',
                  hintText: 'Contoh: QR-PRD-001',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.qr_code_2),
                ),
                onSubmitted: (val) => Navigator.pop(dialogContext, val.trim()),
              ),
              if (currentProducts.isNotEmpty) ...[
                const SizedBox(height: 10),
                const Text(
                  'Uji cepat barang yang sudah ada:',
                  style: TextStyle(fontSize: 12),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: currentProducts.take(2).map((p) {
                    return ActionChip(
                      label: Text('Ada: ${p.code}'),
                      onPressed: () => Navigator.pop(dialogContext, p.code),
                    );
                  }).toList(),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Batal'),
            ),
            FilledButton.icon(
              onPressed: () =>
                  Navigator.pop(dialogContext, qrController.text.trim()),
              icon: const Icon(Icons.qr_code_scanner),
              label: const Text('Proses QR'),
            ),
          ],
        );
      },
    );

    if (!mounted || scannedCode == null || scannedCode.isEmpty) return;

    final existing = _findByCode(currentProducts, scannedCode);
    if (existing == null) {
      // Barang belum ada -> buka form tambah barang dengan kode QR terisi
      _showSnack('Kode "$scannedCode" belum terdaftar. Silakan tambah barang.');
      await _openAddOrEditSheet(initialCode: scannedCode);
    } else {
      // Barang sudah ada -> panggil barang lalu buka input jumlah stok masuk
      setState(() => _selectedForEdit = existing);
      await _openAddQuantityDialog(existing);
    }
  }

  Future<void> _openAddQuantityDialog(ProductItemModel product) async {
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
                Text('Kode QR: ${product.code} • Stok saat ini: ${product.stock}'),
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
        sellerId: widget.sellerId,
        product: product,
        additionalQty: addedQty,
      );
      _showSnack(
        'Stok "${product.name}" ditambah +$addedQty (total: ${product.stock + addedQty}).',
      );
    } catch (e) {
      _showSnack('Gagal menambah jumlah barang: $e');
    }
  }

  Future<void> _openAddOrEditSheet({
    ProductItemModel? existingProduct,
    String? initialCode,
  }) async {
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

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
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
                    style: Theme.of(sheetContext).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: codeController,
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
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Harga (Rp)',
                            border: OutlineInputBorder(),
                          ),
                          validator: (v) {
                            final p = int.tryParse((v ?? '').trim());
                            if (p == null || p < 0) return 'Harga tidak valid';
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: stockController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Jumlah / Stok',
                            border: OutlineInputBorder(),
                          ),
                          validator: (v) {
                            final s = int.tryParse((v ?? '').trim());
                            if (s == null || s < 0) return 'Stok tidak valid';
                            return null;
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: () async {
                      if (!(formKey.currentState?.validate() ?? false)) return;

                      final model = ProductItemModel(
                        id: existingProduct?.id ?? '',
                        code: codeController.text.trim(),
                        name: nameController.text.trim(),
                        price: int.parse(priceController.text.trim()),
                        stock: int.parse(stockController.text.trim()),
                      );

                      try {
                        if (isEditing) {
                          await _datasource.updateProduct(
                            sellerId: widget.sellerId,
                            product: model,
                          );
                        } else {
                          await _datasource.addProduct(
                            sellerId: widget.sellerId,
                            product: model,
                          );
                        }
                        if (sheetContext.mounted) {
                          Navigator.pop(sheetContext, true);
                        }
                      } catch (e) {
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

    if (saved == true) {
      setState(() => _selectedForEdit = null);
      _showSnack(
        isEditing ? 'Barang berhasil diperbarui.' : 'Barang berhasil ditambahkan.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<ProductItemModel>>(
      stream: _datasource.watchProducts(widget.sellerId),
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
                onPressed: () => _onScanQrPressed(allProducts),
                icon: const Icon(Icons.qr_code_scanner),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _openAddOrEditSheet(),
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
                        onPressed: () => _onScanQrPressed(allProducts),
                        icon: const Icon(Icons.qr_code_scanner),
                        label: const Text('Scan QR'),
                      ),
                    ),
                  ],
                ),
              ),
              if (_selectedForEdit != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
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
                child: snapshot.connectionState == ConnectionState.waiting &&
                        allProducts.isEmpty
                    ? const Center(child: CircularProgressIndicator())
                    : filtered.isEmpty
                        ? const Center(
                            child: Text(
                              'Belum ada barang. Tekan "Tambah Barang" atau "Scan QR".',
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
                            itemCount: filtered.length,
                            separatorBuilder: (_, _) =>
                                const Divider(height: 1),
                            itemBuilder: (context, index) {
                              final item = filtered[index];
                              return ListTile(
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
                                      icon: const Icon(Icons.add_circle_outline),
                                      onPressed: () =>
                                          _openAddQuantityDialog(item),
                                    ),
                                    IconButton(
                                      tooltip: 'Edit Barang',
                                      icon: const Icon(Icons.edit_outlined),
                                      onPressed: () {
                                        setState(() => _selectedForEdit = item);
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