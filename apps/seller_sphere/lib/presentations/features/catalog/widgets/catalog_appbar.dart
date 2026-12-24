import 'package:flutter/material.dart';

class CatalogAppBar extends StatelessWidget implements PreferredSizeWidget {
  final int totalCount;
  final int selectedCount;
  final bool isSearching;
  final bool isSelectionMode;
  final int activeFilterCount;
  final VoidCallback? onToggleSearch;
  final VoidCallback? onToggleSelectionMode;
  final VoidCallback? onAddProduct;
  final VoidCallback? onClearSelection;

  const CatalogAppBar({
    super.key,
    required this.totalCount,
    this.selectedCount = 0,
    this.isSearching = false,
    this.isSelectionMode = false,
    this.activeFilterCount = 0,
    this.onToggleSearch,
    this.onToggleSelectionMode,
    this.onAddProduct,
    this.onClearSelection,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    if (isSelectionMode) {
      return AppBar(
        backgroundColor: colorScheme.primaryContainer,
        foregroundColor: colorScheme.onPrimaryContainer,
        leading: IconButton(
          tooltip: 'Batal Pilih',
          icon: const Icon(Icons.close_rounded),
          onPressed: onClearSelection,
        ),
        title: Text(
          '$selectedCount SKU dipilih',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            tooltip: 'Selesai Pilih',
            icon: const Icon(Icons.check_rounded),
            onPressed: onToggleSelectionMode,
          ),
        ],
      );
    }

    return AppBar(
      elevation: 0,
      backgroundColor: colorScheme.surface,
      surfaceTintColor: colorScheme.surfaceTint,
      leading: Builder(
        builder: (context) => IconButton(
          tooltip: 'Menu Katalog',
          icon: const Icon(Icons.menu_rounded),
          onPressed: () => Scaffold.of(context).openDrawer(),
        ),
      ),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Katalog Produk',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          Text(
            '$totalCount SKU terdaftar',
            style: TextStyle(
              fontSize: 11,
              color: colorScheme.primary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
      actions: [
        IconButton(
          tooltip: isSearching ? 'Tutup Pencarian' : 'Cari SKU / Produk',
          icon: Icon(isSearching ? Icons.close_rounded : Icons.search_rounded),
          onPressed: onToggleSearch,
        ),
        IconButton(
          tooltip: 'Tambah Produk',
          icon: const Icon(Icons.add_box_outlined),
          onPressed: onAddProduct,
        ),
        IconButton(
          tooltip: 'Pilih Massal',
          icon: const Icon(Icons.checklist_rounded),
          onPressed: onToggleSelectionMode,
        ),
        Builder(
          builder: (context) => IconButton(
            tooltip: 'Filter & Urutkan',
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
