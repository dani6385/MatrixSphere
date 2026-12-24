import 'package:flutter/material.dart';
import 'package:seller_sphere/presentations/features/stock/data/stock_data.dart';

class StockEndDrawer extends StatelessWidget {
  final StockStatusFilter statusFilter;
  final StockSortBy sortBy;
  final List<StockMovementLog> recentLogs;
  final ValueChanged<StockStatusFilter> onStatusFilterChanged;
  final ValueChanged<StockSortBy> onSortByChanged;
  final VoidCallback onResetFilters;

  const StockEndDrawer({
    super.key,
    required this.statusFilter,
    required this.sortBy,
    required this.recentLogs,
    required this.onStatusFilterChanged,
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
                  'Filter & Log Stok',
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
            Text(
              'Status Stok',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            RadioGroup<StockStatusFilter>(
              groupValue: statusFilter,
              onChanged: (val) {
                if (val == null) return;
                onStatusFilterChanged(val);
                Navigator.pop(context);
              },
              child: Column(
                children: StockStatusFilter.values.map((filter) {
                  return RadioListTile<StockStatusFilter>(
                    contentPadding: EdgeInsets.zero,
                    value: filter,
                    title: Text(_statusLabel(filter)),
                  );
                }).toList(),
              ),
            ),
            const Divider(height: 20),
            Text(
              'Urutkan',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            RadioGroup<StockSortBy>(
              groupValue: sortBy,
              onChanged: (val) {
                if (val == null) return;
                onSortByChanged(val);
                Navigator.pop(context);
              },
              child: Column(
                children: StockSortBy.values.map((sort) {
                  return RadioListTile<StockSortBy>(
                    contentPadding: EdgeInsets.zero,
                    value: sort,
                    title: Text(_sortLabel(sort)),
                  );
                }).toList(),
              ),
            ),
            const Divider(height: 24),
            Text(
              'Mutasi Stok Terbaru',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: 8),
            if (recentLogs.isEmpty)
              const Text('Belum ada riwayat perubahan stok.')
            else
              ...recentLogs.take(5).map((log) {
                final isPlus = log.delta >= 0;
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    radius: 16,
                    backgroundColor: (isPlus ? Colors.green : Colors.red)
                        .withValues(alpha: 0.14),
                    child: Icon(
                      isPlus ? Icons.arrow_downward : Icons.arrow_upward,
                      size: 16,
                      color: isPlus ? Colors.green : Colors.red,
                    ),
                  ),
                  title: Text(
                    '${isPlus ? '+' : ''}${log.delta} • ${log.productName}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    '${StockData.reasonLabel(log.reason)} • Sisa: ${log.afterStock}',
                    style: const TextStyle(fontSize: 12),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }

  String _statusLabel(StockStatusFilter filter) {
    switch (filter) {
      case StockStatusFilter.all:
        return 'Semua SKU';
      case StockStatusFilter.healthy:
        return 'Aman';
      case StockStatusFilter.lowStock:
        return 'Stok Menipis';
      case StockStatusFilter.outOfStock:
        return 'Stok Habis (0)';
      case StockStatusFilter.overstock:
        return 'Berlebih (Overstock)';
    }
  }

  String _sortLabel(StockSortBy sort) {
    switch (sort) {
      case StockSortBy.lowestStock:
        return 'Stok Paling Sedikit';
      case StockSortBy.highestStock:
        return 'Stok Terbanyak';
      case StockSortBy.skuAsc:
        return 'SKU (A–Z)';
      case StockSortBy.recentlyUpdated:
        return 'Terbaru Diubah';
    }
  }
}
