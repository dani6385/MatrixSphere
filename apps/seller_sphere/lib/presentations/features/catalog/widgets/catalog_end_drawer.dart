import 'package:flutter/material.dart';
import 'package:seller_sphere/presentations/features/catalog/data/catalog_data.dart';

class CatalogEndDrawer extends StatelessWidget {
  final CatalogStockFilter stockFilter;
  final CatalogSortBy sortBy;
  final ValueChanged<CatalogStockFilter> onStockFilterChanged;
  final ValueChanged<CatalogSortBy> onSortByChanged;
  final VoidCallback onResetFilters;

  const CatalogEndDrawer({
    super.key,
    required this.stockFilter,
    required this.sortBy,
    required this.onStockFilterChanged,
    required this.onSortByChanged,
    required this.onResetFilters,
  });

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Filter Katalog',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                TextButton(
                  onPressed: () {
                    onResetFilters();
                    Navigator.pop(context);
                  },
                  child: const Text('Reset'),
                ),
              ],
            ),
            const Divider(),
            const SizedBox(height: 6),
            Text(
              'Status & Stok',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: 8),
            ...CatalogStockFilter.values.map((filter) {
              return RadioListTile<CatalogStockFilter>(
                contentPadding: EdgeInsets.zero,
                value: filter,
                // ignore: deprecated_member_use
                groupValue: stockFilter,
                title: Text(_stockLabel(filter)),
                // ignore: deprecated_member_use
                onChanged: (val) {
                  if (val == null) return;
                  onStockFilterChanged(val);
                  Navigator.pop(context);
                },
              );
            }),
            const Divider(height: 24),
            Text(
              'Urutkan Berdasarkan',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: 8),
            ...CatalogSortBy.values.map((sort) {
              return RadioListTile<CatalogSortBy>(
                contentPadding: EdgeInsets.zero,
                value: sort,
                // ignore: deprecated_member_use
                groupValue: sortBy,
                title: Text(_sortLabel(sort)),
                // ignore: deprecated_member_use
                onChanged: (val) {
                  if (val == null) return;
                  onSortByChanged(val);
                  Navigator.pop(context);
                },
              );
            }),
          ],
        ),
      ),
    );
  }

  String _stockLabel(CatalogStockFilter filter) {
    switch (filter) {
      case CatalogStockFilter.all:
        return 'Semua SKU';
      case CatalogStockFilter.active:
        return 'Produk Aktif';
      case CatalogStockFilter.lowStock:
        return 'Stok Menipis (1–5)';
      case CatalogStockFilter.outOfStock:
        return 'Stok Habis (0)';
      case CatalogStockFilter.draft:
        return 'Draft';
    }
  }

  String _sortLabel(CatalogSortBy sort) {
    switch (sort) {
      case CatalogSortBy.newest:
        return 'Terbaru';
      case CatalogSortBy.priceAsc:
        return 'Harga: Terendah';
      case CatalogSortBy.priceDesc:
        return 'Harga: Tertinggi';
      case CatalogSortBy.stockAsc:
        return 'Stok: Paling Sedikit';
      case CatalogSortBy.bestSeller:
        return 'Terlaris';
    }
  }
}
