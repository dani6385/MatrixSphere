import 'package:flutter/material.dart';

class ShopCartEndDrawer extends StatefulWidget {
  final String? shopId;
  final String initialNote;
  final String initialVoucher;
  final String selectedCourier;
  final ValueChanged<String>? onApplyVoucher;
  final void Function({required String note, required String courier})?
  onSavePreferences;
  final VoidCallback? onScanQr;
  final VoidCallback? onReset;

  const ShopCartEndDrawer({
    super.key,
    this.shopId,
    this.initialNote = '',
    this.initialVoucher = '',
    this.selectedCourier = 'Reguler',
    this.onApplyVoucher,
    this.onSavePreferences,
    this.onScanQr,
    this.onReset,
  });

  @override
  State<ShopCartEndDrawer> createState() => _ShopCartEndDrawerState();
}

class _ShopCartEndDrawerState extends State<ShopCartEndDrawer> {
  late final TextEditingController _noteController;
  late final TextEditingController _voucherController;
  late String _courier;

  static const _couriers = ['Reguler', 'Kargo', 'Instant'];

  @override
  void initState() {
    super.initState();
    _noteController = TextEditingController(text: widget.initialNote);
    _voucherController = TextEditingController(text: widget.initialVoucher);
    _courier = _couriers.contains(widget.selectedCourier)
        ? widget.selectedCourier
        : 'Reguler';
  }

  @override
  void dispose() {
    _noteController.dispose();
    _voucherController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final activeShopId = (widget.shopId ?? '').trim();
    final hasActiveShop = activeShopId.isNotEmpty;

    return Drawer(
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                const Icon(Icons.local_shipping_outlined),
                const SizedBox(width: 8),
                Text(
                  'Pengaturan Keranjang',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            if (widget.onScanQr != null) ...[
              const SizedBox(height: 16),
              if (hasActiveShop)
                FilledButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    widget.onScanQr?.call();
                  },
                  icon: const Icon(Icons.qr_code_scanner_rounded),
                  label: Text('Scan Produk ($activeShopId)'),
                )
              else
                OutlinedButton.icon(
                  onPressed: null,
                  icon: const Icon(Icons.qr_code_scanner_rounded),
                  label: const Text('Scan Kamera Produk'),
                ),
              const SizedBox(height: 6),
              Text(
                hasActiveShop
                    ? 'Kamera akan membaca QR/barcode produk dengan harga resmi dari toko $activeShopId.'
                    : 'Masuk ke toko penjual (shopId) terlebih dahulu untuk mengaktifkan kamera scan.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            const SizedBox(height: 16),
            Text(
              'Metode Pengiriman',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final option in _couriers)
                  ChoiceChip(
                    label: Text(option),
                    selected: _courier == option,
                    onSelected: (selected) {
                      if (selected) setState(() => _courier = option);
                    },
                  ),
              ],
            ),
            const SizedBox(height: 20),
            Text(
              'Kode Voucher',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _voucherController,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                      hintText: 'Contoh: SHOP10',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: () {
                    widget.onApplyVoucher?.call(_voucherController.text.trim());
                  },
                  child: const Text('Pakai'),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Text(
              'Catatan untuk Penjual',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _noteController,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: 'Instruksi pengiriman atau packing...',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () {
                widget.onSavePreferences?.call(
                  note: _noteController.text.trim(),
                  courier: _courier,
                );
                Navigator.pop(context);
              },
              child: const Text('Simpan Pengaturan'),
            ),
            if (widget.onReset != null) ...[
              const SizedBox(height: 8),
              TextButton(
                onPressed: () {
                  _noteController.clear();
                  _voucherController.clear();
                  setState(() => _courier = 'Reguler');
                  widget.onReset?.call();
                },
                child: const Text('Reset'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
