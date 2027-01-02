import 'package:flutter/material.dart';

enum ApprovalHistoryStatus {
  all('all', 'Semua'),
  pending('pending', 'Pending'),
  approved('approved', 'Disetujui'),
  rejected('rejected', 'Ditolak');

  final String key;
  final String label;

  const ApprovalHistoryStatus(this.key, this.label);

  static ApprovalHistoryStatus fromRaw(String? raw) {
    final v = (raw ?? '').trim().toLowerCase();
    if (v == 'approved' || v == 'verified' || v == 'active') {
      return ApprovalHistoryStatus.approved;
    }
    if (v == 'rejected' ||
        v == 'revoked' ||
        v == 'blocked' ||
        v == 'suspended') {
      return ApprovalHistoryStatus.rejected;
    }
    return ApprovalHistoryStatus.pending;
  }
}

@immutable
class ApprovalHistoryItem {
  final String id;
  final String shopId;
  final String shopName;
  final ApprovalHistoryStatus status;
  final String rawStatus;
  final String? ownerUid;
  final String? submittedByUid;
  final String? approvedByUid;
  final String? note;
  final int timestampMs;

  const ApprovalHistoryItem({
    required this.id,
    required this.shopId,
    required this.shopName,
    required this.status,
    required this.rawStatus,
    this.ownerUid,
    this.submittedByUid,
    this.approvedByUid,
    this.note,
    required this.timestampMs,
  });

  String get formattedTime {
    if (timestampMs <= 0) return '-';
    final dt = DateTime.fromMillisecondsSinceEpoch(timestampMs).toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(dt.day)}/${two(dt.month)}/${dt.year} ${two(dt.hour)}:${two(dt.minute)}';
  }
}

class ApprovalHistoryBody extends StatelessWidget {
  final List<ApprovalHistoryItem> items;
  final ApprovalHistoryStatus selectedFilter;
  final String searchQuery;
  final bool isLoading;
  final String? errorMessage;
  final TextEditingController searchController;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<ApprovalHistoryStatus> onFilterChanged;
  final Future<void> Function() onRefresh;
  final ValueChanged<ApprovalHistoryItem>? onTapItem;

  const ApprovalHistoryBody({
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

  Color _statusColor(ApprovalHistoryStatus status, ColorScheme scheme) {
    return switch (status) {
      ApprovalHistoryStatus.approved => Colors.green.shade600,
      ApprovalHistoryStatus.rejected => scheme.error,
      ApprovalHistoryStatus.pending ||
      ApprovalHistoryStatus.all => Colors.orange.shade700,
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

    final pendingCount =
        items.where((e) => e.status == ApprovalHistoryStatus.pending).length;
    final approvedCount =
        items.where((e) => e.status == ApprovalHistoryStatus.approved).length;
    final rejectedCount =
        items.where((e) => e.status == ApprovalHistoryStatus.rejected).length;

    final filtered = items.where((item) {
      if (selectedFilter != ApprovalHistoryStatus.all &&
          item.status != selectedFilter) {
        return false;
      }
      if (query.isEmpty) return true;
      return item.shopId.toLowerCase().contains(query) ||
          item.shopName.toLowerCase().contains(query) ||
          (item.approvedByUid ?? '').toLowerCase().contains(query) ||
          (item.ownerUid ?? '').toLowerCase().contains(query);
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
                child: _StatBox(
                  label: 'Pending',
                  count: pendingCount,
                  color: Colors.orange.shade700,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _StatBox(
                  label: 'Disetujui',
                  count: approvedCount,
                  color: Colors.green.shade600,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _StatBox(
                  label: 'Ditolak',
                  count: rejectedCount,
                  color: colorScheme.error,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: searchController,
            onChanged: onSearchChanged,
            decoration: InputDecoration(
              hintText: 'Cari shopId, nama toko, atau approver...',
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
                for (final filter in ApprovalHistoryStatus.values) ...[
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
                    Icons.verified_user_outlined,
                    size: 46,
                    color: colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Belum ada riwayat approval',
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
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${item.shopName} (${item.shopId})',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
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
                            const SizedBox(height: 6),
                            Text(
                              'Waktu: ${item.formattedTime}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                            if (item.approvedByUid != null &&
                                item.approvedByUid!.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                'Approver: ${item.approvedByUid}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                            if (item.note != null &&
                                item.note!.trim().isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                item.note!.trim(),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                            ],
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

class _StatBox extends StatelessWidget {
  final String label;
  final int count;
  final Color color;

  const _StatBox({
    required this.label,
    required this.count,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Column(
        children: [
          Text(
            count.toString(),
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelSmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
