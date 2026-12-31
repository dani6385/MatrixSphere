// D:\matrixsphere\apps\shop_sphere\lib\presentations\screens\orders\widgets\order_body.dart
import 'package:flutter/material.dart';

enum ShopOrderStatus {
  pending('Menunggu', 'Menunggu Pembayaran'),
  processing('Diproses', 'Sedang Diproses'),
  shipped('Dikirim', 'Dalam Pengiriman'),
  delivered('Selesai', 'Pesanan Selesai'),
  cancelled('Dibatalkan', 'Dibatalkan');

  final String shortLabel;
  final String label;
  const ShopOrderStatus(this.shortLabel, this.label);
}

class ShopOrderItem {
  final String id;
  final String code;
  final String shopName;
  final String summaryTitle;
  final int itemCount;
  final int totalAmount;
  final ShopOrderStatus status;
  final String courier;
  final String createdAtLabel;
  final String? trackingNumber;

  const ShopOrderItem({
    required this.id,
    required this.code,
    required this.shopName,
    required this.summaryTitle,
    required this.itemCount,
    required this.totalAmount,
    required this.status,
    this.courier = 'Reguler',
    this.createdAtLabel = '-',
    this.trackingNumber,
  });
}

class OrderBody extends StatelessWidget {
  final List<ShopOrderItem> orders;
  final bool isLoading;
  final String? errorMessage;
  final ShopOrderStatus? selectedStatus;
  final ValueChanged<ShopOrderStatus?>? onSelectStatus;
  final ValueChanged<ShopOrderItem>? onTapOrder;
  final ValueChanged<ShopOrderItem>? onReorder;
  final VoidCallback? onBrowseCatalog;
  final String Function(int amount)? formatCurrency;

  const OrderBody({
    super.key,
    required this.orders,
    this.isLoading = false,
    this.errorMessage,
    this.selectedStatus,
    this.onSelectStatus,
    this.onTapOrder,
    this.onReorder,
    this.onBrowseCatalog,
    this.formatCurrency,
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

  Color _statusColor(ThemeData theme, ShopOrderStatus status) {
    switch (status) {
      case ShopOrderStatus.pending:
        return Colors.orange;
      case ShopOrderStatus.processing:
        return theme.colorScheme.primary;
      case ShopOrderStatus.shipped:
        return Colors.blue;
      case ShopOrderStatus.delivered:
        return Colors.green;
      case ShopOrderStatus.cancelled:
        return theme.colorScheme.error;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (isLoading && orders.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (errorMessage != null && errorMessage!.trim().isNotEmpty && orders.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline, size: 48, color: theme.colorScheme.error),
              const SizedBox(height: 12),
              Text(errorMessage!, textAlign: TextAlign.center),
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

    return Column(
      children: [
        if (isLoading) const LinearProgressIndicator(minHeight: 2),

        // Chip Filter Status Cepat
        SizedBox(
          height: 52,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: const Text('Semua'),
                  selected: selectedStatus == null,
                  onSelected: (_) => onSelectStatus?.call(null),
                ),
              ),
              for (final status in ShopOrderStatus.values)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(status.shortLabel),
                    selected: selectedStatus == status,
                    onSelected: (_) => onSelectStatus?.call(status),
                  ),
                ),
            ],
          ),
        ),

        // Daftar Pesanan atau Empty State
        Expanded(
          child: orders.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.receipt_long_outlined,
                          size: 64,
                          color: theme.colorScheme.outline,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Belum ada pesanan',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Pesanan Anda di Shop Sphere akan muncul di sini.',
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
                            label: const Text('Belanja Sekarang'),
                          ),
                        ],
                      ],
                    ),
                  ),
                )
              : ListView.separated(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    16,
                    16,
                    110 + MediaQuery.viewPaddingOf(context).bottom,
                  ),
                  itemCount: orders.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final order = orders[index];
                    final statusColor = _statusColor(theme, order.status);

                    return Card(
                      elevation: 0,
                      margin: EdgeInsets.zero,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(
                          color: theme.dividerColor.withValues(alpha: 0.55),
                        ),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: onTapOrder != null ? () => onTapOrder!(order) : null,
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.receipt_outlined,
                                    size: 18,
                                    color: theme.colorScheme.primary,
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      '${order.code} • ${order.shopName}',
                                      style: theme.textTheme.labelLarge?.copyWith(
                                        fontWeight: FontWeight.bold,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: statusColor.withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      order.status.shortLabel,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: statusColor,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                order.summaryTitle,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${order.itemCount} item • ${order.courier} • ${order.createdAtLabel}',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                              if (order.trackingNumber != null &&
                                  order.trackingNumber!.trim().isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(
                                  'Resi: ${order.trackingNumber!.trim()}',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: theme.colorScheme.primary,
                                  ),
                                ),
                              ],
                              const Divider(height: 18),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Total Bayar',
                                        style: theme.textTheme.labelSmall,
                                      ),
                                      Text(
                                        _formatRp(order.totalAmount),
                                        style: theme.textTheme.titleSmall?.copyWith(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (onReorder != null)
                                    OutlinedButton.icon(
                                      onPressed: () => onReorder!(order),
                                      icon: const Icon(Icons.replay, size: 16),
                                      label: const Text('Beli Lagi'),
                                    ),
                                ],
                              ),
                            ],
                          ),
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
