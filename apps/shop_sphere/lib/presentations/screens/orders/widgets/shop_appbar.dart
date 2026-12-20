// D:\matrixsphere\apps\shop_sphere\lib\presentations\screens\orders\widgets\order_appbar.dart
import 'package:flutter/material.dart';

class OrderAppBar extends StatelessWidget implements PreferredSizeWidget {
  final int orderCount;
  final String activeFilterLabel;
  final VoidCallback? onRefresh;
  final VoidCallback? onOpenFilterDrawer;

  const OrderAppBar({
    super.key,
    this.orderCount = 0,
    this.activeFilterLabel = 'Semua',
    this.onRefresh,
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
          const Text('Pesanan Shop Sphere'),
          Text(
            '$orderCount pesanan • Filter: $activeFilterLabel',
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
      actions: [
        if (onRefresh != null)
          IconButton(
            tooltip: 'Muat ulang pesanan',
            onPressed: onRefresh,
            icon: const Icon(Icons.refresh),
          ),
        if (onOpenFilterDrawer != null)
          IconButton(
            tooltip: 'Filter & Urutkan',
            onPressed: onOpenFilterDrawer,
            icon: const Icon(Icons.filter_list),
          ),
      ],
    );
  }
}
