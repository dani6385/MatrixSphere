import 'package:flutter/material.dart';
import 'package:seller_sphere/presentations/features/catalog/data/catalog_data.dart';

class CatalogBody extends StatelessWidget {
  final List<CatalogItem> items;
  final int activeCount;
  final int lowStockCount;
  final int outOfStockCount;
  final int draftCount;
  final String selectedCategory;
  final String searchQuery;
  final bool showSearchBar;
  final bool isGridView;
  final bool isSelectionMode;
  final Set<String> selectedIds;
  final ValueChanged<String> onCategoryChanged;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<bool> onToggleViewMode;
  final ValueChanged<String> onToggleSelectItem;
  final void Function(CatalogItem item, bool isActive) onToggleActive;
  final void Function(CatalogItem item, int delta) onAdjustStock;
  final ValueChanged<CatalogItem> onEditItem;
  final VoidCallback onBulkActivate;
  final VoidCallback onBulkDeactivate;

  const CatalogBody({
    super.key,
    required this.items,
    required this.activeCount,
    required this.lowStockCount,
    required this.outOfStockCount,
    required this.draftCount,
    required this.selectedCategory,
    required this.searchQuery,
    required this.showSearchBar,
    required this.isGridView,
    required this.isSelectionMode,
    required this.selectedIds,
    required this.onCategoryChanged,
    required this.onSearchChanged,
    required this.onToggleViewMode,
    required this.onToggleSelectItem,
    required this.onToggleActive,
    required this.onAdjustStock,
    required this.onEditItem,
    required this.onBulkActivate,
    required this.onBulkDeactivate,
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
              hintText: 'Cari nama produk atau SKU...',
              prefixIcon: const Icon(Icons.search_rounded),
              isDense: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
        _buildSummaryStrip(context),
        const SizedBox(height: 12),
        _buildCategoryRow(context),
        if (isSelectionMode) ...[
          const SizedBox(height: 12),
          _buildBulkActionBar(context),
        ],
        const SizedBox(height: 12),
        if (items.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 56),
            child: Center(
              child: Text('Tidak ada item katalog yang sesuai.'),
            ),
          )
        else if (isGridView)
          _buildGrid(context)
        else
          ...items.map((item) => _buildListCard(context, item)),
      ],
    );
  }

  Widget _buildSummaryStrip(BuildContext context) {
    final chips = [
      ('Aktif', '$activeCount', Colors.green),
      ('Menipis', '$lowStockCount', Colors.orange),
      ('Habis', '$outOfStockCount', Colors.red),
      ('Draft', '$draftCount', Colors.blueGrey),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: chips.map((entry) {
          final (label, value, color) = entry;
          return Container(
            margin: const EdgeInsets.only(right: 8),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Theme.of(context).dividerColor),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircleAvatar(radius: 4, backgroundColor: color),
                const SizedBox(width: 6),
                Text(
                  '$label: ',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                Text(
                  value,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildCategoryRow(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: SizedBox(
            height: 38,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: CatalogData.categories.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final category = CatalogData.categories[index];
                return ChoiceChip(
                  label: Text(category),
                  selected: category == selectedCategory,
                  onSelected: (_) => onCategoryChanged(category),
                );
              },
            ),
          ),
        ),
        const SizedBox(width: 8),
        IconButton.outlined(
          tooltip: isGridView ? 'Tampilan List' : 'Tampilan Grid',
          icon: Icon(
            isGridView ? Icons.view_list_rounded : Icons.grid_view_rounded,
          ),
          onPressed: () => onToggleViewMode(!isGridView),
        ),
      ],
    );
  }

  Widget _buildBulkActionBar(BuildContext context) {
    return Card(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          children: [
            Text(
              'Aksi ${selectedIds.length} SKU:',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            const Spacer(),
            TextButton(
              onPressed: selectedIds.isEmpty ? null : onBulkActivate,
              child: const Text('Aktifkan'),
            ),
            TextButton(
              onPressed: selectedIds.isEmpty ? null : onBulkDeactivate,
              child: const Text('Nonaktifkan'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildListCard(BuildContext context, CatalogItem item) {
    final isSelected = selectedIds.contains(item.id);
    final stockColor = item.stock == 0
        ? Colors.red
        : (item.stock <= 5 ? Colors.orange : Colors.green);

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: isSelected
              ? Theme.of(context).colorScheme.primary
              : Theme.of(context).dividerColor,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (isSelectionMode)
                  Checkbox(
                    value: isSelected,
                    onChanged: (_) => onToggleSelectItem(item.id),
                  ),
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  ),
                  child: const Icon(Icons.inventory_2_outlined),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              item.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                          if (item.isDraft)
                            Container(
                              margin: const EdgeInsets.only(left: 6),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.blueGrey.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Text(
                                'DRAFT',
                                style: TextStyle(fontSize: 10),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${item.sku} • ${item.category}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        CatalogData.formatIdr(item.price),
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: item.isActive,
                  onChanged: (v) => onToggleActive(item, v),
                ),
              ],
            ),
            const Divider(height: 16),
            Row(
              children: [
                Text(
                  'Stok: ${item.stock}',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: stockColor,
                  ),
                ),
                const SizedBox(width: 6),
                IconButton.outlined(
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.remove, size: 16),
                  onPressed: item.stock > 0
                      ? () => onAdjustStock(item, -1)
                      : null,
                ),
                IconButton.outlined(
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.add, size: 16),
                  onPressed: () => onAdjustStock(item, 1),
                ),
                const Spacer(),
                Text(
                  'Terjual ${item.sold}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                IconButton(
                  tooltip: 'Edit SKU',
                  icon: const Icon(Icons.edit_outlined, size: 20),
                  onPressed: () => onEditItem(item),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGrid(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 0.88,
      ),
      itemBuilder: (context, index) {
        final item = items[index];
        final isSelected = selectedIds.contains(item.id);
        return Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(
              color: isSelected
                  ? Theme.of(context).colorScheme.primary
                  : Theme.of(context).dividerColor,
            ),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: isSelectionMode
                ? () => onToggleSelectItem(item.id)
                : () => onEditItem(item),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        color: Theme.of(context)
                            .colorScheme
                            .surfaceContainerHighest,
                      ),
                      child: const Icon(Icons.inventory_2_outlined, size: 34),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    item.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    CatalogData.formatIdr(item.price),
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                  Text(
                    'Stok: ${item.stock} • Terjual: ${item.sold}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
