import 'package:flutter/material.dart';
import 'package:matrix_sphere/presentations/features/wallet/data/wallet_data.dart';

enum PayrollHistoryStatus {
  all('all', 'Semua'),
  draft('draft', 'Draft'),
  pending('pending', 'Pending'),
  verified('verified', 'Terverifikasi'),
  approved('approved', 'Disetujui'),
  paid('paid', 'Dibayar'),
  rejected('rejected', 'Ditolak');

  final String key;
  final String label;

  const PayrollHistoryStatus(this.key, this.label);

  static PayrollHistoryStatus fromRaw(String? raw) {
    final v = (raw ?? '').trim().toLowerCase();
    for (final s in values) {
      if (s.key == v) return s;
    }
    return PayrollHistoryStatus.pending;
  }
}

@immutable
class PayrollHistoryItem {
  final String id;
  final String periodLabel;
  final num amount;
  final PayrollHistoryStatus status;
  final String? verifiedByUid;
  final String? approvedByUid;
  final String? disbursedByUid;
  final String? note;
  final int timestampMs;

  const PayrollHistoryItem({
    required this.id,
    required this.periodLabel,
    required this.amount,
    required this.status,
    this.verifiedByUid,
    this.approvedByUid,
    this.disbursedByUid,
    this.note,
    this.timestampMs = 0,
  });
}

class PayrollHistoryBody extends StatelessWidget {
  final List<PayrollHistoryItem> items;
  final PayrollHistoryStatus selectedFilter;
  final bool isLoading;
  final String? errorMessage;
  final ValueChanged<PayrollHistoryStatus> onFilterChanged;
  final Future<void> Function() onRefresh;
  final ValueChanged<PayrollHistoryItem>? onTapItem;

  const PayrollHistoryBody({
    super.key,
    required this.items,
    required this.selectedFilter,
    required this.isLoading,
    this.errorMessage,
    required this.onFilterChanged,
    required this.onRefresh,
    this.onTapItem,
  });

  Color _statusColor(PayrollHistoryStatus status, ColorScheme scheme) {
    return switch (status) {
      PayrollHistoryStatus.paid => Colors.green.shade600,
      PayrollHistoryStatus.approved => Colors.teal.shade600,
      PayrollHistoryStatus.verified => scheme.primary,
      PayrollHistoryStatus.rejected => scheme.error,
      PayrollHistoryStatus.pending ||
      PayrollHistoryStatus.draft ||
      PayrollHistoryStatus.all => Colors.orange.shade700,
    };
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final num totalPaid = items
        .where((e) => e.status == PayrollHistoryStatus.paid)
        .fold<num>(0, (sum, e) => sum + e.amount);

    final filtered = selectedFilter == PayrollHistoryStatus.all
        ? items
        : items.where((e) => e.status == selectedFilter).toList();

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
                  Icons.payments_rounded,
                  color: colorScheme.primary,
                  size: 32,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Total Gaji Dibayar',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        WalletData.formatRupiah(totalPaid),
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  '${items.length} slip',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final filter in PayrollHistoryStatus.values) ...[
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
                    Icons.receipt_long_outlined,
                    size: 46,
                    color: colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Belum ada riwayat penggajian',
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
                                    item.periodLabel,
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    WalletData.formatTimestamp(
                                      item.timestampMs > 0
                                          ? item.timestampMs
                                          : null,
                                    ),
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  WalletData.formatRupiah(item.amount),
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
