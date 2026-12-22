import 'package:flutter/material.dart';
import 'transaction_data.dart';

class TransactionBody extends StatefulWidget {
  final List<TransactionItem> items;
  final String searchQuery;
  final TransactionType? typeFilter;
  final Future<void> Function()? onRefresh;
  final ValueChanged<TransactionItem>? onItemTap;

  const TransactionBody({
    super.key,
    required this.items,
    this.searchQuery = '',
    this.typeFilter,
    this.onRefresh,
    this.onItemTap,
  });

  @override
  State<TransactionBody> createState() => _TransactionBodyState();
}

class _TransactionBodyState extends State<TransactionBody> {
  TransactionStatus? _statusFilter;

  List<TransactionItem> get _filteredItems {
    final q = widget.searchQuery.trim().toLowerCase();
    final list = widget.items.where((item) {
      if (widget.typeFilter != null && item.type != widget.typeFilter) {
        return false;
      }
      if (_statusFilter != null && item.status != _statusFilter) {
        return false;
      }
      if (q.isEmpty) return true;
      return item.title.toLowerCase().contains(q) ||
          item.referenceCode.toLowerCase().contains(q) ||
          item.category.toLowerCase().contains(q) ||
          item.channel.toLowerCase().contains(q) ||
          (item.counterparty?.toLowerCase().contains(q) ?? false);
    }).toList();

    list.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return list;
  }

  String _formatCurrency(double value, {bool signed = false, bool isIncome = true}) {
    final abs = value.abs();
    final sign = signed ? (isIncome ? '+ ' : '- ') : '';
    if (abs >= 1e9) return '${sign}Rp ${(abs / 1e9).toStringAsFixed(2)}M';
    if (abs >= 1e6) return '${sign}Rp ${(abs / 1e6).toStringAsFixed(2)}jt';
    if (abs >= 1e3) return '${sign}Rp ${(abs / 1e3).toStringAsFixed(0)}rb';
    return '${sign}Rp ${abs.toStringAsFixed(0)}';
  }

  String _dateBucket(DateTime ts, DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(ts.year, ts.month, ts.day);
    final diff = today.difference(day).inDays;
    if (diff <= 0) return 'Hari ini';
    if (diff == 1) return 'Kemarin';
    return '${day.day.toString().padLeft(2, '0')}/${day.month.toString().padLeft(2, '0')}/${day.year}';
  }

  (String label, Color color) _statusMeta(
    TransactionStatus status,
    ColorScheme scheme,
  ) {
    switch (status) {
      case TransactionStatus.completed:
        return ('Selesai', const Color(0xFF16A34A));
      case TransactionStatus.pending:
        return ('Pending', Colors.orange);
      case TransactionStatus.failed:
        return ('Gagal', scheme.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final now = DateTime.now();
    final filtered = _filteredItems;

    final totalIncome = filtered
        .where((i) => i.type == TransactionType.income && i.status != TransactionStatus.failed)
        .fold<double>(0, (sum, i) => sum + i.amount);
    final totalExpense = filtered
        .where((i) => i.type == TransactionType.expense && i.status != TransactionStatus.failed)
        .fold<double>(0, (sum, i) => sum + i.amount);
    final net = totalIncome - totalExpense;

    final List<Object> rows = [];
    String? lastBucket;
    for (final item in filtered) {
      final bucket = _dateBucket(item.timestamp, now);
      if (bucket != lastBucket) {
        rows.add(bucket);
        lastBucket = bucket;
      }
      rows.add(item);
    }

    return RefreshIndicator(
      onRefresh: widget.onRefresh ?? () async {},
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          // KPI Ringkasan
          Row(
            children: [
              Expanded(
                child: _SummaryCard(
                  label: 'Pemasukan',
                  value: _formatCurrency(totalIncome),
                  color: const Color(0xFF16A34A),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _SummaryCard(
                  label: 'Pengeluaran',
                  value: _formatCurrency(totalExpense),
                  color: const Color(0xFFDC2626),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _SummaryCard(
                  label: 'Selisih',
                  value: _formatCurrency(net),
                  color: net >= 0 ? scheme.primary : scheme.error,
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Filter Status
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ChoiceChip(
                  label: const Text('Semua Status'),
                  selected: _statusFilter == null,
                  onSelected: (_) => setState(() => _statusFilter = null),
                ),
                const SizedBox(width: 8),
                for (final st in TransactionStatus.values) ...[
                  ChoiceChip(
                    label: Text(_statusMeta(st, scheme).$1),
                    selected: _statusFilter == st,
                    onSelected: (_) => setState(
                      () => _statusFilter = _statusFilter == st ? null : st,
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),

          const SizedBox(height: 8),

          if (rows.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 64),
              child: Column(
                children: [
                  Icon(
                    Icons.receipt_long_outlined,
                    size: 56,
                    color: scheme.onSurfaceVariant,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Tidak ada transaksi yang sesuai.',
                    style: TextStyle(color: scheme.onSurfaceVariant),
                  ),
                ],
              ),
            )
          else
            ...rows.map((entry) {
              if (entry is String) {
                return Padding(
                  padding: const EdgeInsets.fromLTRB(4, 14, 4, 6),
                  child: Text(
                    entry.toUpperCase(),
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                        ),
                  ),
                );
              }

              final item = entry as TransactionItem;
              final isIncome = item.type == TransactionType.income;
              final amountColor =
                  isIncome ? const Color(0xFF16A34A) : const Color(0xFFDC2626);
              final (statusLabel, statusColor) =
                  _statusMeta(item.status, scheme);

              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                child: ListTile(
                  onTap: widget.onItemTap == null
                      ? null
                      : () => widget.onItemTap!(item),
                  leading: CircleAvatar(
                    backgroundColor: amountColor.withValues(alpha: 0.14),
                    child: Icon(
                      isIncome ? Icons.south_west : Icons.north_east,
                      color: amountColor,
                    ),
                  ),
                  title: Text(
                    item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    '${item.referenceCode} • ${item.channel}\n${item.category}',
                  ),
                  isThreeLine: true,
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        _formatCurrency(
                          item.amount,
                          signed: true,
                          isIncome: isIncome,
                        ),
                        style: TextStyle(
                          color: amountColor,
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: statusColor.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          statusLabel,
                          style: TextStyle(
                            color: statusColor,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _SummaryCard({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: scheme.onSurfaceVariant,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: color,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}
