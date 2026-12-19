// D:\matrixsphere\apps\shop_sphere\lib\presentations\screens\cart\widgets\shop_cart_appbar.dart
import 'package:flutter/material.dart';

class ShopCartAppBar extends StatelessWidget implements PreferredSizeWidget {
  final int itemCount;
  final bool hasItems;
  final VoidCallback? onRefresh;
  final VoidCallback? onClearCart;
  final VoidCallback? onOpenFilterDrawer;

  const ShopCartAppBar({
    super.key,
    this.itemCount = 0,
    this.hasItems = false,
    this.onRefresh,
    this.onClearCart,
    this.onOpenFilterDrawer,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AppBar(
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Keranjang Shop Sphere'),
          Text(
            itemCount > 0 ? '$itemCount item dipilih' : 'Belum ada item',
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
      actions: [
        if (onRefresh != null)
          IconButton(
            tooltip: 'Muat ulang keranjang',
            onPressed: onRefresh,
            icon: const Icon(Icons.refresh),
          ),
        if (hasItems && onClearCart != null)
          IconButton(
            tooltip: 'Kosongkan keranjang',
            onPressed: onClearCart,
            icon: const Icon(Icons.delete_sweep_outlined),
          ),
        if (onOpenFilterDrawer != null)
          IconButton(
            tooltip: 'Catatan & Pengiriman',
            onPressed: onOpenFilterDrawer,
            icon: const Icon(Icons.tune),
          ),
      ],
    );
  }
}
