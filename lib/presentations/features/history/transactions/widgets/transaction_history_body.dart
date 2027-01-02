import 'package:flutter/material.dart';
import 'package:matrix_sphere/presentations/features/wallet/data/wallet_data.dart';

enum TransactionHistoryStatus {
  all('all', 'Semua'),
  pending('pending', 'Pending'),
  processing('processing', 'Diproses'),
  completed('completed', 'Selesai'),
  cancelled('cancelled', 'Dibatalkan');

  final String key;
  final String label;

  const TransactionHistoryStatus(this.key, this.label);

  static TransactionHistoryStatus fromRaw(String? raw) {
    final v = (raw ?? '').trim().toLowerCase();
    if (v == 'completed' || v == 'done' || v == 'success' || v == 'paid') {
      return TransactionHistoryStatus.completed;
    }
    if (v == 'processing' || v == 'shipped' || v == 'packed' || v == 'dikirim') {
      return TransactionHistoryStatus.processing;
    }
    if (v == 'cancelled' || v == 'canceled' || v == 'rejected' || v == 'failed') {
      return TransactionHistoryStatus.cancelled;
    }
    return TransactionHistoryStatus.pending;
  }
}

@immutable
class TransactionHistoryItem {
  final String id;
  final String code;
  final String title;
  final num totalAmount;
  final TransactionHistoryStatus status;
  final String rawStatus;
  final String? shopId;
  final int timestampMs;

  const TransactionHistoryItem({
    required this.id,
    required this.code,
    required this.title,
    required this.totalAmount,
    required this.status,
    required this.rawStatus,
    this.shopId,
    this.timestampMs = 0,
  });
}

class TransactionHistoryBody extends StatelessWidget {
  final List<TransactionHistoryItem> items;
  final TransactionHistoryStatus selectedFilter;
  final String searchQuery;
  final bool isLoading;
  final String? errorMessage;
  final TextEditingController searchController;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<TransactionHistoryStatus> onFilterChanged;
  final Future<void> Function() onRefresh;
  final ValueChanged<TransactionHistoryItem>? onTapItem;

  const TransactionHistoryBody({
    super.key,
    required this.items,
    required this.selectedFilter,
    required this.searchQuery,
    required this.isLoading,
    this.errorMessage,
    required this.searchController,
    required this.onSearchChanged,
    required this.onFilterChanged,
    required this.onRefresh,
    this.onTapItem,
  });

  Color _statusColor(TransactionHistoryStatus status, ColorScheme scheme) {
    return switch (status) {
      TransactionHistoryStatus.completed => Colors.green.shade600,
      TransactionHistoryStatus.processing => scheme.primary,
      TransactionHistoryStatus.cancelled => scheme.error,
      TransactionHistoryStatus.pending ||
      TransactionHistoryStatus.all => Colors.orange.shade700,
    };
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final query = searchQuery.trim().toLowerCase();

    final filtered = items.where((item) {
      if (selectedFilter != TransactionHistoryStatus.all &&
          item.status != selectedFilter) {
        return false;
      }
      if (query.isEmpty) return true;
      return item.code.toLowerCase().contains(query) ||
          item.title.toLowerCase().contains(query) ||
          (item.shopId ?? '').toLowerCase().contains(query);
    }).toList();

    final num totalCompleted = items
        .where((e) => e.status == TransactionHistoryStatus.completed)
        .fold<num>(0, (sum, e) => sum + e.totalAmount);

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          16,
          12,
          16,
          32 + MediaQuery.viewPaddingOf(context).bottom,
        ),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: colorScheme.primaryContainer.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: colorScheme.outlineVariant.withValues(alpha: 0.5),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.receipt_long_rounded,
                  color: colorScheme.primary,
                  size: 30,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Total Transaksi Selesai',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      Text(
                        WalletData.formatRupiah(totalCompleted),
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  '${items.length} order',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: searchController,
            onChanged: onSearchChanged,
            decoration: InputDecoration(
              hintText: 'Cari kode order, produk, atau shopId...',
              prefixIcon: const Icon(Icons.search_rounded),
              isDense: true,
              suffixIcon: searchQuery.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () {
                        searchController.clear();
                        onSearchChanged('');
                      },
                    ),
            ),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final filter in TransactionHistoryStatus.values) ...[
                  ChoiceChip(
                    label: Text(filter.label),
                    selected: selectedFilter == filter,
                    onSelected: (_) => onFilterChanged(filter),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (errorMessage != null && errorMessage!.trim().isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colorScheme.errorContainer.withValues(alpha: 0.72),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                errorMessage!.trim(),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onErrorContainer,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (filtered.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 48),
              child: Column(
                children: [
                  Icon(
                    Icons.shopping_bag_outlined,
                    size: 46,
                    color: colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Belum ada riwayat transaksi',
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            )
          else
            for (final item in filtered) ...[
              Builder(
                builder: (_) {
                  final badgeColor = _statusColor(item.status, colorScheme);
                  return Card(
                    elevation: 0,
                    margin: EdgeInsets.zero,
                    color: colorScheme.surfaceContainerLow,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(
                        color: colorScheme.outlineVariant.withValues(
                          alpha: 0.5,
                        ),
                      ),
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: onTapItem != null ? () => onTapItem!(item) : null,
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.code,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    item.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    WalletData.formatTimestamp(
                                      item.timestampMs > 0
                                          ? item.timestampMs
                                          : null,
                                    ),
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  WalletData.formatRupiah(item.totalAmount),
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: badgeColor.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    item.status.label,
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: badgeColor,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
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
              const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }
}
