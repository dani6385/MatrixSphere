import 'package:flutter/material.dart';
import 'package:matrix_sphere/presentations/features/wallet/data/wallet_data.dart';

enum WalletHistoryFilter {
  all('Semua'),
  transactions('Mutasi'),
  topupRequests('Pengajuan Top Up'),
  credit('Saldo Masuk'),
  debit('Saldo Keluar');

  final String label;
  const WalletHistoryFilter(this.label);
}

class WalletHistoryBody extends StatelessWidget {
  final List<WalletTransactionItem> items;
  final String currency;
  final WalletHistoryFilter selectedFilter;
  final bool isLoading;
  final String? errorMessage;
  final ValueChanged<WalletHistoryFilter> onFilterChanged;
  final Future<void> Function() onRefresh;
  final ValueChanged<WalletTransactionItem>? onTapItem;

  const WalletHistoryBody({
    super.key,
    required this.items,
    this.currency = 'IDR',
    required this.selectedFilter,
    required this.isLoading,
    this.errorMessage,
    required this.onFilterChanged,
    required this.onRefresh,
    this.onTapItem,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final num totalCredit = items
        .where((e) => !e.isTopupRequest && e.isCredit)
        .fold<num>(0, (sum, e) => sum + e.amount);
    final num totalDebit = items
        .where((e) => !e.isTopupRequest && !e.isCredit)
        .fold<num>(0, (sum, e) => sum + e.amount);

    final filtered = items.where((item) {
      return switch (selectedFilter) {
        WalletHistoryFilter.all => true,
        WalletHistoryFilter.transactions => !item.isTopupRequest,
        WalletHistoryFilter.topupRequests => item.isTopupRequest,
        WalletHistoryFilter.credit => item.isCredit,
        WalletHistoryFilter.debit => !item.isCredit,
      };
    }).toList();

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
          Row(
            children: [
              Expanded(
                child: _WalletStatCard(
                  label: 'Total Masuk',
                  value: WalletData.formatRupiah(
                    totalCredit,
                    currency: currency,
                  ),
                  color: Colors.green.shade600,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _WalletStatCard(
                  label: 'Total Keluar',
                  value: WalletData.formatRupiah(
                    totalDebit,
                    currency: currency,
                  ),
                  color: colorScheme.error,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final filter in WalletHistoryFilter.values) ...[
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
                    Icons.account_balance_wallet_outlined,
                    size: 46,
                    color: colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Belum ada riwayat dompet',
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
                  final badgeColor = WalletData.statusColor(
                    item.status,
                    colorScheme,
                  );
                  final amountColor = item.isCredit
                      ? Colors.green.shade600
                      : colorScheme.error;
                  final prefix = item.isCredit ? '+' : '-';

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
                    child: ListTile(
                      onTap: onTapItem != null ? () => onTapItem!(item) : null,
                      leading: CircleAvatar(
                        backgroundColor: amountColor.withValues(alpha: 0.14),
                        child: Icon(
                          item.isCredit
                              ? Icons.south_west_rounded
                              : Icons.north_east_rounded,
                          size: 18,
                          color: amountColor,
                        ),
                      ),
                      title: Text(
                        item.description,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      subtitle: Text(
                        WalletData.formatTimestamp(item.createdAtMs),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '$prefix${WalletData.formatRupiah(item.amount, currency: currency)}',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: amountColor,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            WalletData.statusLabel(item.status),
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: badgeColor,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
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

class _WalletStatCard extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _WalletStatCard({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleMedium?.copyWith(
              color: color,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}
