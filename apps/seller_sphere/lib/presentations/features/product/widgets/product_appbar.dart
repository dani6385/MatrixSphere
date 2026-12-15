// matrixsphere/apps/seller_sphere/lib/presentations/screens/products/widgets/product_appbar.dart
import 'package:flutter/material.dart';

class ProductAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String? shopId;
  final VoidCallback onScanPressed;
  final VoidCallback onAddPressed;

  const ProductAppBar({
    super.key,
    this.shopId,
    required this.onScanPressed,
    required this.onAddPressed,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final cleanShopId = (shopId ?? '').trim();

    return AppBar(
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Kelola Produk'),
          if (cleanShopId.isNotEmpty)
            Text(
              'Shop: $cleanShopId',
              style: Theme.of(context).textTheme.bodySmall,
            ),
        ],
      ),
      actions: [
        IconButton(
          tooltip: 'Scan QR / Barcode',
          icon: const Icon(Icons.qr_code_scanner),
          onPressed: onScanPressed,
        ),
        IconButton(
          tooltip: 'Tambah Produk',
          icon: const Icon(Icons.add_box_outlined),
          onPressed: onAddPressed,
        ),
      ],
    );
  }
}
