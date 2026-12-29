import 'package:flutter/material.dart';

import '../data/product_data.dart';

class ProductBody extends StatelessWidget {
  final List<SellerProductItem> products;
  final String selectedCategory;
  final ProductStatusFilter selectedFilter;
  final bool isSearching;
  final bool isLoading;
  final bool canManageProducts;
  final String? shopId;
  final String? errorMessage;

  final ValueChanged<String> onCategoryChanged;
  final ValueChanged<ProductStatusFilter> onFilterChanged;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback? onAddProduct;
  final ValueChanged<SellerProductItem>? onEditProduct;
  final ValueChanged<SellerProductItem>? onDeleteProduct;
  final void Function(SellerProductItem product, bool isActive)? onToggleActive;
  final void Function(SellerProductItem product, int delta)? onAdjustStock;
  final Future<void> Function()? onRefresh;

  const ProductBody({
    super.key,
    required this.products,
    required this.selectedCategory,
    required this.selectedFilter,
    this.isSearching = false,
    this.isLoading = false,
    this.canManageProducts = false,
    this.shopId,
    this.errorMessage,
    required this.onCategoryChanged,
    required this.onFilterChanged,
    required this.onSearchChanged,
    this.onAddProduct,
    this.onEditProduct,
    this.onDeleteProduct,
    this.onToggleActive,
    this.onAdjustStock,
    this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final bottomPadding = MediaQuery.viewPaddingOf(context).bottom + 96.0;

    final content = ListView(
      padding: EdgeInsets.fromLTRB(16, 12, 16, bottomPadding),
      children: [
        // Info Status Toko / Mode Lihat Saja
        Card(
          elevation: 0,
          color: (canManageProducts ? Colors.green : Colors.orange)
              .withValues(alpha: 0.10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(
              color: (canManageProducts ? Colors.green : Colors.orange)
                  .withValues(alpha: 0.40),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                Icon(
                  canManageProducts
                      ? Icons.storefront_rounded
                      : Icons.lock_outline_rounded,
                  size: 18,
                  color: canManageProducts ? Colors.green : Colors.orange,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    canManageProducts
                        ? 'Terhubung ke products/${shopId ?? '-'}'
                        : 'Mode lihat saja — login sebagai seller terverifikasi '
                          'untuk menambah/mengubah produk.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),

        if (isSearching) ...[
          TextField(
            autofocus: true,
            onChanged: onSearchChanged,
            decoration: const InputDecoration(
              hintText: 'Cari nama produk atau SKU...',
              prefixIcon: Icon(Icons.search),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
        ],

        if (errorMessage != null && errorMessage!.trim().isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(
              errorMessage!,
              style: TextStyle(color: scheme.error, fontSize: 12),
            ),
          ),
        ],

        // Filter Kategori
        SizedBox(
          height: 36,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: ProductData.categories.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final cat = ProductData.categories[index];
              final selected = cat == selectedCategory;
              return ChoiceChip(
                label: Text(cat),
                selected: selected,
                visualDensity: VisualDensity.compact,
                onSelected: (_) => onCategoryChanged(cat),
              );
            },
          ),
        ),
        const SizedBox(height: 8),

        // Filter Status
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: const [
              (ProductStatusFilter.all, 'Semua'),
              (ProductStatusFilter.active, 'Aktif'),
              (ProductStatusFilter.voucherWifi, 'Voucher WiFi'),
              (ProductStatusFilter.lowStock, 'Stok Menipis'),
              (ProductStatusFilter.outOfStock, 'Habis'),
              (ProductStatusFilter.draft, 'Draft'),
            ].map((entry) {
              final (filter, label) = entry;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: FilterChip(
                  label: Text(label),
                  selected: selectedFilter == filter,
                  visualDensity: VisualDensity.compact,
                  onSelected: (_) => onFilterChanged(filter),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 12),

        if (isLoading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 48),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (products.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 48),
            child: Column(
              children: [
                Icon(
                  Icons.inventory_2_outlined,
                  size: 48,
                  color: scheme.onSurfaceVariant.withValues(alpha: 0.6),
                ),
                const SizedBox(height: 10),
                const Text('Belum ada produk yang cocok.'),
                if (canManageProducts && onAddProduct != null) ...[
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: onAddProduct,
                    icon: const Icon(Icons.add),
                    label: const Text('Tambah Produk Pertama'),
                  ),
                ],
              ],
            ),
          )
        else
          ...products.map(
            (product) => _ProductCard(
              product: product,
              canManage: canManageProducts,
              onEdit: onEditProduct != null
                  ? () => onEditProduct!(product)
                  : null,
              onDelete: onDeleteProduct != null
                  ? () => onDeleteProduct!(product)
                  : null,
              onToggleActive: onToggleActive != null
                  ? (val) => onToggleActive!(product, val)
                  : null,
              onAdjustStock: onAdjustStock != null
                  ? (delta) => onAdjustStock!(product, delta)
                  : null,
            ),
          ),
      ],
    );

    if (onRefresh == null) return content;
    return RefreshIndicator(onRefresh: onRefresh!, child: content);
  }
}

class _ProductCard extends StatelessWidget {
  final SellerProductItem product;
  final bool canManage;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final ValueChanged<bool>? onToggleActive;
  final ValueChanged<int>? onAdjustStock;

  const _ProductCard({
    required this.product,
    required this.canManage,
    this.onEdit,
    this.onDelete,
    this.onToggleActive,
    this.onAdjustStock,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final hasImage =
        product.imageUrl != null && product.imageUrl!.trim().isNotEmpty;

    final Color stockColor = product.isOutOfStock
        ? Colors.red
        : product.isLowStock
        ? Colors.orange
        : Colors.green;

    return Card(
      elevation: 0.5,
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: hasImage
                      ? Image.network(
                          product.imageUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Icon(
                            product.isMikrotikVoucher
                                ? Icons.confirmation_number_outlined
                                : Icons.inventory_2_outlined,
                          ),
                        )
                      : Icon(
                          product.isMikrotikVoucher
                              ? Icons.confirmation_number_outlined
                              : Icons.inventory_2_outlined,
                          color: scheme.primary,
                        ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            product.sku,
                            style: TextStyle(
                              fontSize: 11,
                              fontFamily: 'monospace',
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          if (product.isMikrotikVoucher)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 1,
                              ),
                              decoration: BoxDecoration(
                                color: scheme.primary.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                'Voucher WiFi',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: scheme.primary,
                                ),
                              ),
                            ),
                          if (product.isDraft)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 1,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.grey.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Text(
                                'Draft',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        product.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        ProductData.formatRupiah(product.price),
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: scheme.primary,
                        ),
                      ),
                      if (product.isMikrotikVoucher &&
                          (product.mikrotikProfile != null ||
                              product.mikrotikDuration != null))
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(
                            [
                              if (product.mikrotikProfile != null)
                                product.mikrotikProfile!,
                              if (product.mikrotikDuration != null)
                                product.mikrotikDuration!,
                              if (product.mikrotikQuotaLabel != null)
                                product.mikrotikQuotaLabel!,
                            ].join(' • '),
                            style: TextStyle(
                              fontSize: 11,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                if (canManage)
                  Switch(
                    value: product.isActive && !product.isDraft,
                    onChanged: onToggleActive,
                  ),
              ],
            ),
            const Divider(height: 16),
            Row(
              children: [
                Text(
                  'Stok: ${product.stock}',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: stockColor,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  'Terjual: ${product.sold}',
                  style: TextStyle(
                    fontSize: 12,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const Spacer(),
                if (canManage) ...[
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: 'Kurangi stok',
                    onPressed: product.stock > 0
                        ? () => onAdjustStock?.call(-1)
                        : null,
                    icon: const Icon(Icons.remove_circle_outline, size: 20),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: 'Tambah stok',
                    onPressed: () => onAdjustStock?.call(1),
                    icon: const Icon(Icons.add_circle_outline, size: 20),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: 'Edit produk',
                    onPressed: onEdit,
                    icon: const Icon(Icons.edit_outlined, size: 20),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: 'Hapus produk',
                    onPressed: onDelete,
                    icon: Icon(
                      Icons.delete_outline,
                      size: 20,
                      color: scheme.error,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
