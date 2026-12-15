// matrixsphere/apps/seller_sphere/lib/peresentation/screens/transactions/widgets/transaction_body.dart
import 'package:flutter/material.dart';
import 'package:shared_ui/shared_ui.dart';

class _CartItem {
  final String code;
  final String name;
  final int price;
  int qty;

  _CartItem({
    required this.code,
    required this.name,
    this.price = 0,
    this.qty = 1,
  });

  int get subtotal => price * qty;
}

class TransactionBody extends StatefulWidget {
  final Future<Map<String, dynamic>?> Function(String code)? onLookupProduct;
  final Future<void> Function(List<Map<String, dynamic>>)? onCartChanged;
  final double bottomSafePadding;

  const TransactionBody({
    super.key,
    this.onLookupProduct,
    this.onCartChanged,
    required this.bottomSafePadding,
  });

  @override
  State<TransactionBody> createState() => _TransactionBodyState();
}

class _TransactionBodyState extends State<TransactionBody>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final List<_CartItem> _cart = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  int get _totalAmount => _cart.fold(0, (sum, item) => sum + item.subtotal);

  void _notifyCartChanged() {
    if (widget.onCartChanged == null) return;
    widget.onCartChanged!(
      _cart
          .map(
            (e) => {
              'code': e.code,
              'name': e.name,
              'price': e.price,
              'qty': e.qty,
              'subtotal': e.subtotal,
            },
          )
          .toList(),
    );
  }

  Future<void> _addCodeToCart(
    String rawCode, {
    String? customName,
    int? customPrice,
  }) async {
    final code = rawCode.trim();
    if (code.isEmpty) return;

    String resolvedName = (customName ?? '').trim();
    int resolvedPrice = customPrice ?? 0;

    if (widget.onLookupProduct != null &&
        (resolvedName.isEmpty || resolvedPrice <= 0)) {
      try {
        final found = await widget.onLookupProduct!(code);
        if (found != null) {
          if (resolvedName.isEmpty) {
            resolvedName = (found['name'] ?? found['productName'] ?? '')
                .toString()
                .trim();
          }
          if (resolvedPrice <= 0) {
            final rawPrice = found['price'] ?? found['unitPrice'];
            if (rawPrice is num) {
              resolvedPrice = rawPrice.round();
            } else if (rawPrice != null) {
              resolvedPrice = int.tryParse(rawPrice.toString()) ?? 0;
            }
          }
        }
      } catch (_) {}
    }

    if (resolvedName.isEmpty) {
      resolvedName = 'Produk ($code)';
    }

    if (!mounted) return;
    setState(() {
      final idx = _cart.indexWhere(
        (item) => item.code.toLowerCase() == code.toLowerCase(),
      );
      if (idx >= 0) {
        _cart[idx].qty += 1;
      } else {
        _cart.add(
          _CartItem(
            code: code,
            name: resolvedName,
            price: resolvedPrice,
            qty: 1,
          ),
        );
      }
    });
    _notifyCartChanged();

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Dimasukkan ke keranjang: $resolvedName'),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  void _updateQty(int index, int delta) {
    setState(() {
      final nextQty = _cart[index].qty + delta;
      if (nextQty <= 0) {
        _cart.removeAt(index);
      } else {
        _cart[index].qty = nextQty;
      }
    });
    _notifyCartChanged();
  }

  Future<void> _openScanQrPopup() async {
    final codeController = TextEditingController();
    final nameController = TextEditingController();
    final priceController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            Future<void> scanFromCamera() async {
              try {
                final scanned = await Navigator.of(ctx).push<String>(
                  MaterialPageRoute(builder: (_) => const BarcodeScanPage()),
                );
                if (scanned != null && scanned.trim().isNotEmpty) {
                  setDialogState(() {
                    codeController.text = scanned.trim();
                  });
                }
              } catch (e) {
                if (!ctx.mounted) return;
                ScaffoldMessenger.of(ctx)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(
                    SnackBar(content: Text('Gagal membuka kamera scan: $e')),
                  );
              }
            }

            return AlertDialog(
              title: const Row(
                children: [
                  Icon(Icons.qr_code_scanner),
                  SizedBox(width: 8),
                  Expanded(child: Text('Scan QR / Input Kode Produk')),
                ],
              ),
              content: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextFormField(
                        controller: codeController,
                        autofocus: true,
                        textInputAction: TextInputAction.next,
                        decoration: InputDecoration(
                          labelText: 'Kode QR / SKU / Barcode',
                          hintText: 'Scan atau ketik kode produk...',
                          prefixIcon: const Icon(Icons.qr_code_2),
                          suffixIcon: IconButton(
                            tooltip: 'Scan via Kamera',
                            icon: const Icon(Icons.camera_alt_outlined),
                            onPressed: scanFromCamera,
                          ),
                          border: const OutlineInputBorder(),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Kode QR / produk wajib diisi';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: nameController,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Nama Produk (Opsional)',
                          hintText: 'Otomatis jika kode terdaftar',
                          prefixIcon: Icon(Icons.inventory_2_outlined),
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: priceController,
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) {
                          if (formKey.currentState?.validate() ?? false) {
                            Navigator.of(dialogContext).pop(true);
                          }
                        },
                        decoration: const InputDecoration(
                          labelText: 'Harga Satuan Rp (Opsional)',
                          hintText: '0',
                          prefixIcon: Icon(Icons.payments_outlined),
                          border: OutlineInputBorder(),
                        ),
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
                FilledButton.icon(
                  onPressed: () {
                    if (formKey.currentState?.validate() ?? false) {
                      Navigator.of(dialogContext).pop(true);
                    }
                  },
                  icon: const Icon(Icons.add_shopping_cart),
                  label: const Text('Masuk Keranjang'),
                ),
              ],
            );
          },
        );
      },
    );

    if (confirmed == true) {
      final parsedPrice = int.tryParse(priceController.text.trim()) ?? 0;
      await _addCodeToCart(
        codeController.text,
        customName: nameController.text,
        customPrice: parsedPrice,
      );
    }

    codeController.dispose();
    nameController.dispose();
    priceController.dispose();
  }

  String _formatCurrency(int amount) {
    final str = amount.abs().toString();
    final buffer = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) buffer.write('.');
      buffer.write(str[i]);
    }
    return '${amount < 0 ? '-' : ''}Rp ${buffer.toString()}';
  }

  @override
  Widget build(BuildContext context) {
    final effectiveBottom = widget.bottomSafePadding > 0
        ? widget.bottomSafePadding
        : MediaQuery.of(context).padding.bottom + 24;

    return Padding(
      padding: EdgeInsets.fromLTRB(12, 12, 12, effectiveBottom),
      child: Column(
        children: [
          TabBar(
            controller: _tabController,
            tabs: [
              Tab(
                icon: const Icon(Icons.point_of_sale),
                text: _cart.isEmpty
                    ? 'Transaction'
                    : 'Transaction (${_cart.length})',
              ),
              const Tab(icon: Icon(Icons.inventory_2_outlined), text: 'Order'),
            ],
          ),
          const SizedBox(height: 8),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildTransactionTab(context),
                ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: const [
                    SizedBox(height: 120),
                    Center(child: Text('Order')),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTransactionTab(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FilledButton.icon(
            onPressed: _openScanQrPopup,
            icon: const Icon(Icons.qr_code_scanner),
            label: const Text('Scan QR / Input Kode ke Keranjang'),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: theme.colorScheme.outlineVariant),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Keranjang (${_cart.length} item)',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (_cart.isNotEmpty)
                          TextButton(
                            onPressed: () {
                              setState(() => _cart.clear());
                              _notifyCartChanged();
                            },
                            child: const Text('Kosongkan'),
                          ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  Expanded(
                    child: _cart.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.shopping_cart_outlined,
                                  size: 44,
                                  color: theme.colorScheme.outline,
                                ),
                                const SizedBox(height: 8),
                                const Text(
                                  'Keranjang masih kosong.\nTekan tombol Scan QR di atas untuk menambah item.',
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.all(12),
                            itemCount: _cart.length,
                            separatorBuilder: (_, _) =>
                                const Divider(height: 12),
                            itemBuilder: (context, index) {
                              final item = _cart[index];
                              return Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          item.name,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w600,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        Text(
                                          'Kode: ${item.code} • ${_formatCurrency(item.price)}',
                                          style: theme.textTheme.bodySmall,
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.remove_circle_outline,
                                    ),
                                    onPressed: () => _updateQty(index, -1),
                                  ),
                                  Text(
                                    '${item.qty}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.add_circle_outline),
                                    onPressed: () => _updateQty(index, 1),
                                  ),
                                ],
                              );
                            },
                          ),
                  ),
                  const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Total Keranjang',
                              style: TextStyle(fontSize: 12),
                            ),
                            Text(
                              _formatCurrency(_totalAmount),
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                          ],
                        ),
                        FilledButton.icon(
                          onPressed: _cart.isEmpty
                              ? null
                              : () {
                                  ScaffoldMessenger.of(context)
                                    ..hideCurrentSnackBar()
                                    ..showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'Transaksi ${_cart.length} item (${_formatCurrency(_totalAmount)}) siap diproses.',
                                        ),
                                      ),
                                    );
                                },
                          icon: const Icon(Icons.check_circle_outline),
                          label: const Text('Proses'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
