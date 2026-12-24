import 'package:flutter/material.dart';

class StockAppBar extends StatelessWidget implements PreferredSizeWidget {
  final int totalSku;
  final int alertCount;
  final int activeFilterCount;
  final bool isSearching;
  final VoidCallback? onToggleSearch;
  final VoidCallback? onQuickRestock;

  const StockAppBar({
    super.key,
    required this.totalSku,
    required this.alertCount,
    this.activeFilterCount = 0,
    this.isSearching = false,
    this.onToggleSearch,
    this.onQuickRestock,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return AppBar(
      elevation: 0,
      backgroundColor: colorScheme.surface,
      surfaceTintColor: colorScheme.surfaceTint,
      leading: Builder(
        builder: (context) => IconButton(
          tooltip: 'Menu Toko',
          icon: const Icon(Icons.menu_rounded),
          onPressed: () => Scaffold.of(context).openDrawer(),
        ),
      ),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Stok Produk',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          Text(
            alertCount > 0
                ? '$totalSku SKU • $alertCount perlu perhatian'
                : '$totalSku SKU terpantau aman',
            style: TextStyle(
              fontSize: 11,
              color: alertCount > 0 ? Colors.orange.shade800 : colorScheme.primary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
      actions: [
        IconButton(
          tooltip: isSearching ? 'Tutup Pencarian' : 'Cari SKU / Rak',
          icon: Icon(isSearching ? Icons.close_rounded : Icons.search_rounded),
          onPressed: onToggleSearch,
        ),
        IconButton(
          tooltip: 'Restock Cepat',
          icon: const Icon(Icons.add_task_rounded),
          onPressed: onQuickRestock,
        ),
        Builder(
          builder: (context) => IconButton(
            tooltip: 'Filter & Log Stok',
            icon: Badge(
              isLabelVisible: activeFilterCount > 0,
              label: Text('$activeFilterCount'),
              child: const Icon(Icons.tune_rounded),
            ),
            onPressed: () => Scaffold.of(context).openEndDrawer(),
          ),
        ),
        const SizedBox(width: 4),
      ],
    );
  }
}
