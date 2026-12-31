import 'package:flutter/material.dart';
import 'package:seller_sphere/presentations/screens/home/data/home_data.dart';

class HomeBody extends StatelessWidget {
  final List<SellerProduct> products;
  final String selectedCategory;
  final String searchQuery;
  final bool showSearchBar;
  final ValueChanged<String> onCategoryChanged;
  final ValueChanged<String> onSearchChanged;
  final void Function(SellerProduct product, bool isActive) onToggleProductActive;
  final ValueChanged<SellerProduct> onEditProduct;

  const HomeBody({
    super.key,
    required this.products,
    required this.selectedCategory,
    required this.searchQuery,
    required this.showSearchBar,
    required this.onCategoryChanged,
    required this.onSearchChanged,
    required this.onToggleProductActive,
    required this.onEditProduct,
  });

  @override
  Widget build(BuildContext context) {
    final filtered = products.where((p) {
      final matchCategory =
          selectedCategory == 'Semua' || p.category == selectedCategory;
      final q = searchQuery.trim().toLowerCase();
      final matchQuery = q.isEmpty ||
          p.name.toLowerCase().contains(q) ||
          p.id.toLowerCase().contains(q);
      return matchCategory && matchQuery;
    }).toList();

    return RefreshIndicator(
      onRefresh: () async {
        await Future<void>.delayed(const Duration(milliseconds: 400));
      },
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          16,
          12,
          16,
          110 + MediaQuery.viewPaddingOf(context).bottom,
        ),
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
          _buildKpiGrid(context),
          const SizedBox(height: 18),
          _buildCategoryChips(context),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Produk Saya (${filtered.length})',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              Text(
                'Status Aktif',
                style: Theme.of(context).textTheme.labelMedium,
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (filtered.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: Center(
                child: Text('Tidak ada produk yang cocok dengan filter.'),
              ),
            )
          else
            ...filtered.map((product) => _buildProductCard(context, product)),
        ],
      ),
    );
  }

  Widget _buildKpiGrid(BuildContext context) {
    final items = [
      (
        'Omzet Hari Ini',
        HomeData.formatIdr(HomeData.todayRevenue),
        Icons.payments_outlined,
      ),
      (
        'Perlu Dikirim',
        '${HomeData.pendingOrders} pesanan',
        Icons.local_shipping_outlined,
      ),
      (
        'Stok Menipis',
        '${HomeData.lowStockCount} SKU',
        Icons.warning_amber_rounded,
      ),
      (
        'Rating Toko',
        '${HomeData.storeRating} / 5.0',
        Icons.star_outline_rounded,
      ),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 1.75,
      ),
      itemBuilder: (context, index) {
        final (label, value, icon) = items[index];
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
                    Icon(icon, size: 18),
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
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildCategoryChips(BuildContext context) {
    return SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: HomeData.categories.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final category = HomeData.categories[index];
          final isSelected = category == selectedCategory;
          return ChoiceChip(
            label: Text(category),
            selected: isSelected,
            onSelected: (_) => onCategoryChanged(category),
          );
        },
      ),
    );
  }

  Widget _buildProductCard(BuildContext context, SellerProduct product) {
    final stockColor = product.stock == 0
        ? Colors.red
        : (product.stock <= 5 ? Colors.orange : Colors.green);

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: Theme.of(context).dividerColor),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
          ),
          child: const Icon(Icons.inventory_2_outlined),
        ),
        title: Text(
          product.name,
          style: const TextStyle(fontWeight: FontWeight.w600),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                HomeData.formatIdr(product.price),
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
              Text(
                'Stok: ${product.stock}',
                style: TextStyle(fontSize: 12, color: stockColor),
              ),
              Text(
                'Terjual: ${product.sold}',
                style: const TextStyle(fontSize: 12),
              ),
            ],
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Switch(
              value: product.isActive,
              onChanged: (val) => onToggleProductActive(product, val),
            ),
            IconButton(
              tooltip: 'Edit Produk',
              icon: const Icon(Icons.edit_outlined, size: 20),
              onPressed: () => onEditProduct(product),
            ),
          ],
        ),
      ),
    );
  }
}
