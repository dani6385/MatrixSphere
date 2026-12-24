import 'package:flutter/material.dart';
import 'package:seller_sphere/presentations/features/stock/data/stock_data.dart';

class StockBody extends StatelessWidget {
  final List<StockProductItem> items;
  final int totalAvailable;
  final int totalReserved;
  final int lowStockCount;
  final int outOfStockCount;
  final String selectedCategory;
  final String searchQuery;
  final bool showSearchBar;
  final ValueChanged<String> onCategoryChanged;
  final ValueChanged<String> onSearchChanged;
  final void Function(StockProductItem item, int delta) onQuickAdjust;
  final ValueChanged<StockProductItem> onOpenOpname;

  const StockBody({
    super.key,
    required this.items,
    required this.totalAvailable,
    required this.totalReserved,
    required this.lowStockCount,
    required this.outOfStockCount,
    required this.selectedCategory,
    required this.searchQuery,
    required this.showSearchBar,
    required this.onCategoryChanged,
    required this.onSearchChanged,
    required this.onQuickAdjust,
    required this.onOpenOpname,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        if (showSearchBar) ...[
          TextField(
            onChanged: onSearchChanged,
            decoration: InputDecoration(
              hintText: 'Cari nama produk, SKU, atau lokasi rak...',
              prefixIcon: const Icon(Icons.search_rounded),
              isDense: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
        _buildMetricsGrid(context),
        const SizedBox(height: 14),
        SizedBox(
          height: 38,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: StockData.categories.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final cat = StockData.categories[index];
              return ChoiceChip(
                label: Text(cat),
                selected: cat == selectedCategory,
                onSelected: (_) => onCategoryChanged(cat),
              );
            },
          ),
        ),
        const SizedBox(height: 14),
        if (items.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 56),
            child: Center(
              child: Text('Tidak ada data stok yang cocok dengan filter.'),
            ),
          )
        else
          ...items.map((item) => _buildStockCard(context, item)),
      ],
    );
  }

  Widget _buildMetricsGrid(BuildContext context) {
    final metrics = [
      ('Stok Tersedia', '$totalAvailable unit', Icons.inventory_2_outlined, Colors.green),
      ('Sedang Dipesan', '$totalReserved unit', Icons.shopping_bag_outlined, Colors.blue),
      ('Stok Menipis', '$lowStockCount SKU', Icons.warning_amber_rounded, Colors.orange),
      ('Stok Habis', '$outOfStockCount SKU', Icons.remove_shopping_cart_outlined, Colors.red),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: metrics.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 1.85,
      ),
      itemBuilder: (context, index) {
        final (label, value, icon, accent) = metrics[index];
        return Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: Theme.of(context).dividerColor),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(icon, size: 17, color: accent),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        label,
                        style: Theme.of(context).textTheme.bodySmall,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                Text(
                  value,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildStockCard(BuildContext context, StockProductItem item) {
    final statusColor = item.isOutOfStock
        ? Colors.red
        : item.isLowStock
            ? Colors.orange
            : item.isOverstock
                ? Colors.blue
                : Colors.green;

    final statusLabel = item.isOutOfStock
        ? 'Habis'
        : item.isLowStock
            ? 'Menipis'
            : item.isOverstock
                ? 'Berlebih'
                : 'Aman';

    final ratio = item.maxThreshold <= 0
        ? 0.0
        : (item.availableStock / item.maxThreshold).clamp(0.0, 1.0);

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: Theme.of(context).dividerColor),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${item.sku} • ${item.rackLocation}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    statusLabel,
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: ratio,
                minHeight: 7,
                color: statusColor,
                backgroundColor:
                    Theme.of(context).colorScheme.surfaceContainerHighest,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Tersedia: ${item.availableStock} • Reserved: ${item.reservedStock} • Min: ${item.minThreshold} / Max: ${item.maxThreshold}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const Divider(height: 16),
            Row(
              children: [
                IconButton.outlined(
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Kurangi 1',
                  icon: const Icon(Icons.remove, size: 16),
                  onPressed: item.availableStock > 0
                      ? () => onQuickAdjust(item, -1)
                      : null,
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Text(
                    '${item.availableStock}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                IconButton.outlined(
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Tambah 1',
                  icon: const Icon(Icons.add, size: 16),
                  onPressed: () => onQuickAdjust(item, 1),
                ),
                const Spacer(),
                FilledButton.tonalIcon(
                  onPressed: () => onOpenOpname(item),
                  icon: const Icon(Icons.fact_check_outlined, size: 18),
                  label: const Text('Opname'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
