import 'package:flutter/material.dart';

class TransactionCartSummaryCard extends StatelessWidget {
  final List<dynamic> cartItems;
  final int totalAmount;
  final bool isSubmitting;
  final String Function(int amount) formatCurrency;
  final void Function(String productId, int delta) onUpdateQty;
  final VoidCallback onSubmit;

  const TransactionCartSummaryCard({
    super.key,
    required this.cartItems,
    required this.totalAmount,
    required this.isSubmitting,
    required this.formatCurrency,
    required this.onUpdateQty,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: Theme.of(context).colorScheme.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
            child: Text(
              'Item Transaksi (${cartItems.length})',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: cartItems.isEmpty
                ? const Center(
                    child: Text(
                      'Belum ada produk dipilih. Gunakan pencarian atau Scan.',
                      style: TextStyle(fontSize: 13),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    itemCount: cartItems.length,
                    itemBuilder: (context, index) {
                      final entry = cartItems[index];
                      return Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              '${entry.product.name} (Rp ${formatCurrency(entry.subtotal)})',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.remove_circle_outline),
                                onPressed: () =>
                                    onUpdateQty(entry.product.id, -1),
                              ),
                              Text('${entry.qty}'),
                              IconButton(
                                icon: const Icon(Icons.add_circle_outline),
                                onPressed: () =>
                                    onUpdateQty(entry.product.id, 1),
                              ),
                            ],
                          ),
                        ],
                      );
                    },
                  ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Total Transaksi',
                      style: TextStyle(fontSize: 12),
                    ),
                    Text(
                      'Rp ${formatCurrency(totalAmount)}',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                  ],
                ),
                FilledButton.icon(
                  onPressed: isSubmitting ? null : onSubmit,
                  icon: isSubmitting
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.check_circle_outline),
                  label: Text(
                    isSubmitting ? 'Menyimpan...' : 'Simpan Transaksi',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}