// D:\matrixsphere\apps\shop_sphere\lib\presentations\screens\cart\widgets\shop_cart_body.dart
import 'package:flutter/material.dart';

class ShopCartItem {
  final String id;
  final String name;
  final String? variant;
  final String? shopName;
  final int price;
  final int quantity;
  final bool selected;
  final String? imageUrl;

  const ShopCartItem({
    required this.id,
    required this.name,
    this.variant,
    this.shopName,
    required this.price,
    this.quantity = 1,
    this.selected = true,
    this.imageUrl,
  });

  int get subtotal => price * quantity;

  ShopCartItem copyWith({
    String? id,
    String? name,
    String? variant,
    String? shopName,
    int? price,
    int? quantity,
    bool? selected,
    String? imageUrl,
  }) {
    return ShopCartItem(
      id: id ?? this.id,
      name: name ?? this.name,
      variant: variant ?? this.variant,
      shopName: shopName ?? this.shopName,
      price: price ?? this.price,
      quantity: quantity ?? this.quantity,
      selected: selected ?? this.selected,
      imageUrl: imageUrl ?? this.imageUrl,
    );
  }
}

class ShopCartBody extends StatelessWidget {
  final List<ShopCartItem> items;
  final bool isLoading;
  final String? errorMessage;
  final String? voucherCode;
  final int discountAmount;
  final int shippingFee;
  final String Function(int amount)? formatCurrency;
  final ValueChanged<String>? onToggleSelect;
  final ValueChanged<bool>? onToggleSelectAll;
  final void Function(String itemId, int newQuantity)? onQuantityChanged;
  final ValueChanged<String>? onRemoveItem;
  final VoidCallback? onBrowseCatalog;
  final VoidCallback? onCheckout;

  const ShopCartBody({
    super.key,
    required this.items,
    this.isLoading = false,
    this.errorMessage,
    this.voucherCode,
    this.discountAmount = 0,
    this.shippingFee = 0,
    this.formatCurrency,
    this.onToggleSelect,
    this.onToggleSelectAll,
    this.onQuantityChanged,
    this.onRemoveItem,
    this.onBrowseCatalog,
    this.onCheckout,
  });

  String _formatRp(int amount) {
    if (formatCurrency != null) return formatCurrency!(amount);
    final str = amount.abs().toString();
    final buf = StringBuffer();
    for (var i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) buf.write('.');
      buf.write(str[i]);
    }
    return '${amount < 0 ? '-' : ''}Rp ${buf.toString()}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (isLoading && items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (errorMessage != null && errorMessage!.trim().isNotEmpty && items.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.error_outline,
                size: 48,
                color: theme.colorScheme.error,
              ),
              const SizedBox(height: 12),
              Text(
                errorMessage!,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium,
              ),
              if (onBrowseCatalog != null) ...[
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: onBrowseCatalog,
                  child: const Text('Kembali ke Katalog'),
                ),
              ],
            ],
          ),
        ),
      );
    }

    if (items.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.shopping_cart_outlined,
                size: 64,
                color: theme.colorScheme.outline,
              ),
              const SizedBox(height: 12),
              Text(
                'Keranjang masih kosong',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Tambahkan produk dari katalog Shop Sphere untuk mulai belanja.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              if (onBrowseCatalog != null) ...[
                const SizedBox(height: 18),
                FilledButton.icon(
                  onPressed: onBrowseCatalog,
                  icon: const Icon(Icons.storefront_outlined),
                  label: const Text('Jelajahi Produk'),
                ),
              ],
            ],
          ),
        ),
      );
    }

    final selectedItems = items.where((e) => e.selected).toList();
    final allSelected = items.isNotEmpty && selectedItems.length == items.length;
    final subtotal = selectedItems.fold<int>(0, (sum, e) => sum + e.subtotal);
    final total = (subtotal - discountAmount + shippingFee).clamp(0, 1 << 50);

    return Column(
      children: [
        if (isLoading) const LinearProgressIndicator(minHeight: 2),

        // Bar Pilih Semua
        Material(
          color: theme.colorScheme.surfaceContainerLow,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Row(
              children: [
                Checkbox(
                  value: allSelected,
                  tristate: !allSelected && selectedItems.isNotEmpty,
                  onChanged: (val) => onToggleSelectAll?.call(val ?? false),
                ),
                Text(
                  'Pilih Semua (${items.length})',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                if (voucherCode != null && voucherCode!.trim().isNotEmpty)
                  Chip(
                    visualDensity: VisualDensity.compact,
                    label: Text('Voucher: ${voucherCode!.trim()}'),
                  ),
              ],
            ),
          ),
        ),

        // Daftar Item
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final item = items[index];
              return _buildCartCard(context, theme, item);
            },
          ),
        ),

        // Ringkasan & Checkout
        Container(
          padding: EdgeInsets.fromLTRB(
            16,
            12,
            16,
            96 + MediaQuery.viewPaddingOf(context).bottom,
          ),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            border: Border(
              top: BorderSide(
                color: theme.dividerColor.withValues(alpha: 0.5),
              ),
            ),
          ),
          child: SafeArea(
            top: false,
            bottom: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _summaryRow(theme, 'Subtotal', _formatRp(subtotal)),
                if (discountAmount > 0)
                  _summaryRow(
                    theme,
                    'Diskon',
                    '-${_formatRp(discountAmount)}',
                    valueColor: Colors.green,
                  ),
                if (shippingFee > 0)
                  _summaryRow(theme, 'Ongkir', _formatRp(shippingFee)),
                const Divider(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Total (${selectedItems.length} item)',
                            style: theme.textTheme.labelMedium,
                          ),
                          Text(
                            _formatRp(total),
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    FilledButton.icon(
                      onPressed: selectedItems.isEmpty ? null : onCheckout,
                      icon: const Icon(Icons.shopping_bag_outlined),
                      label: const Text('Checkout'),
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 14,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCartCard(
    BuildContext context,
    ThemeData theme,
    ShopCartItem item,
  ) {
    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: theme.dividerColor.withValues(alpha: 0.55),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Checkbox(
              value: item.selected,
              onChanged: (_) => onToggleSelect?.call(item.id),
            ),
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(10),
              ),
              clipBehavior: Clip.antiAlias,
              child: (item.imageUrl != null && item.imageUrl!.isNotEmpty)
                  ? Image.network(
                      item.imageUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const Icon(
                        Icons.inventory_2_outlined,
                      ),
                    )
                  : const Icon(Icons.inventory_2_outlined),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          item.name,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (onRemoveItem != null)
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          tooltip: 'Hapus item',
                          onPressed: () => onRemoveItem!(item.id),
                          icon: const Icon(
                            Icons.close,
                            size: 18,
                            color: Colors.grey,
                          ),
                        ),
                    ],
                  ),
                  if (item.variant != null && item.variant!.isNotEmpty)
                    Text(
                      item.variant!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  if (item.shopName != null && item.shopName!.isNotEmpty)
                    Text(
                      item.shopName!,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _formatRp(item.subtotal),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Row(
                        children: [
                          _qtyButton(
                            theme,
                            icon: Icons.remove,
                            onTap: item.quantity > 1
                                ? () => onQuantityChanged?.call(
                                      item.id,
                                      item.quantity - 1,
                                    )
                                : null,
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            child: Text(
                              '${item.quantity}',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          _qtyButton(
                            theme,
                            icon: Icons.add,
                            onTap: () => onQuantityChanged?.call(
                              item.id,
                              item.quantity + 1,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _qtyButton(
    ThemeData theme, {
    required IconData icon,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: theme.dividerColor.withValues(alpha: onTap != null ? 0.8 : 0.3),
          ),
        ),
        child: Icon(
          icon,
          size: 16,
          color: onTap != null ? null : theme.disabledColor,
        ),
      ),
    );
  }

  Widget _summaryRow(
    ThemeData theme,
    String label,
    String value, {
    Color? valueColor,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: theme.textTheme.bodySmall),
          Text(
            value,
            style: theme.textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w600,
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }
}
