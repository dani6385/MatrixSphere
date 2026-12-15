// matrixsphere/apps/seller_sphere/lib/presentations/screens/products/widgets/product_body.dart
import 'package:flutter/material.dart';
import 'package:seller_sphere/presentations/features/product/models/product_item_model.dart';


class ProductBody extends StatelessWidget {
  final List<ProductItemModel> products;
  final String searchQuery;
  final TextEditingController searchController;
  final double bottomSafePadding;
  final String? selectedProductId;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;
  final VoidCallback onScanPressed;
  final ValueChanged<ProductItemModel> onEditProduct;
  final ValueChanged<ProductItemModel> onAddStockProduct;

  const ProductBody({
    super.key,
    required this.products,
    required this.searchQuery,
    required this.searchController,
    required this.bottomSafePadding,
    this.selectedProductId,
    required this.onSearchChanged,
    required this.onClearSearch,
    required this.onScanPressed,
    required this.onEditProduct,
    required this.onAddStockProduct,
  });

  String _formatCurrency(int amount) {
    final str = amount.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) buffer.write('.');
      buffer.write(str[i]);
    }
    return 'Rp ${buffer.toString()}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final q = searchQuery.trim().toLowerCase();

    final filtered = q.isEmpty
        ? products
        : products.where((item) {
            return item.name.toLowerCase().contains(q) ||
                item.code.toLowerCase().contains(q) ||
                item.id.toLowerCase().contains(q);
          }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: searchController,
                  onChanged: onSearchChanged,
                  decoration: InputDecoration(
                    hintText: 'Cari nama barang atau kode QR/SKU...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: searchQuery.trim().isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: onClearSearch,
                          )
                        : null,
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                height: 46,
                child: FilledButton.tonalIcon(
                  onPressed: onScanPressed,
                  icon: const Icon(Icons.qr_code_scanner),
                  label: const Text('Scan'),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      q.isEmpty
                          ? 'Belum ada produk terdaftar.'
                          : 'Produk dengan kata kunci "$searchQuery" tidak ditemukan.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : ListView.separated(
                  padding: EdgeInsets.fromLTRB(12, 4, 12, bottomSafePadding),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final product = filtered[index];
                    final isSelected =
                        selectedProductId != null &&
                        selectedProductId == product.id;
                    final firstImage = product.imageUrls.isNotEmpty
                        ? product.imageUrls.first
                        : null;

                    return Card(
                      elevation: 0,
                      color: isSelected
                          ? theme.colorScheme.secondaryContainer.withValues(
                              alpha: 0.45,
                            )
                          : null,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(
                          color: isSelected
                              ? theme.colorScheme.primary
                              : theme.colorScheme.outlineVariant,
                        ),
                      ),
                      child: ListTile(
                        leading: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: firstImage != null
                              ? Image.network(
                                  firstImage,
                                  width: 52,
                                  height: 52,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => Container(
                                    width: 52,
                                    height: 52,
                                    color: theme
                                        .colorScheme
                                        .surfaceContainerHighest,
                                    child: const Icon(
                                      Icons.broken_image_outlined,
                                    ),
                                  ),
                                )
                              : Container(
                                  width: 52,
                                  height: 52,
                                  color:
                                      theme.colorScheme.surfaceContainerHighest,
                                  child: const Icon(Icons.inventory_2_outlined),
                                ),
                        ),
                        title: Text(
                          product.name,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          'Kode: ${product.code} • Stok: ${product.stock}\n${_formatCurrency(product.price)}',
                        ),
                        isThreeLine: true,
                        onTap: () => onEditProduct(product),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: 'Tambah Stok',
                              icon: const Icon(Icons.add_circle_outline),
                              onPressed: () => onAddStockProduct(product),
                            ),
                            IconButton(
                              tooltip: 'Edit Barang',
                              icon: const Icon(Icons.edit_outlined),
                              onPressed: () => onEditProduct(product),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
