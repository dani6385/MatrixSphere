import 'package:flutter/material.dart';

class ProductAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final int activeCount;
  final int totalCount;
  final bool isSearching;
  final bool canManageProducts;
  final VoidCallback? onToggleSearch;
  final VoidCallback? onAddProduct;
  final VoidCallback? onRefresh;

  const ProductAppBar({
    super.key,
    this.title = 'Produk Toko',
    this.activeCount = 0,
    this.totalCount = 0,
    this.isSearching = false,
    this.canManageProducts = false,
    this.onToggleSearch,
    this.onAddProduct,
    this.onRefresh,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight + 4);

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final canPop = Navigator.of(context).canPop();

    return AppBar(
      elevation: 1,
      backgroundColor: colorScheme.surface,
      surfaceTintColor: colorScheme.surfaceTint,
      leading: canPop
          ? IconButton(
              icon: const Icon(Icons.arrow_back),
              tooltip: 'Kembali',
              onPressed: () => Navigator.of(context).maybePop(),
            )
          : null,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          Text(
            '$activeCount Aktif / $totalCount Total Produk',
            style: TextStyle(
              fontSize: 11,
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
      actions: [
        IconButton(
          icon: Icon(isSearching ? Icons.close : Icons.search),
          tooltip: isSearching ? 'Tutup Pencarian' : 'Cari Produk',
          onPressed: onToggleSearch,
        ),
        if (canManageProducts && onAddProduct != null)
          IconButton(
            icon: const Icon(Icons.add_box_outlined),
            tooltip: 'Tambah Produk',
            onPressed: onAddProduct,
          ),
        IconButton(
          icon: const Icon(Icons.refresh),
          tooltip: 'Sinkronkan RTDB',
          onPressed: onRefresh,
        ),
      ],
    );
  }
}
