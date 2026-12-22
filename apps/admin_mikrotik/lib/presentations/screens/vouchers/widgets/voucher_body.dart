import 'package:flutter/material.dart';

enum VoucherFilter { all, unused, active, expired }

class MikrotikVoucher {
  final String id;
  final String code;
  final String profile;
  final String duration;
  final String price;
  final VoucherFilter status;
  final String? photoUrl;

  const MikrotikVoucher({
    required this.id,
    required this.code,
    required this.profile,
    required this.duration,
    required this.price,
    required this.status,
    this.photoUrl,
  });
}

class VoucherBody extends StatelessWidget {
  final List<MikrotikVoucher> vouchers;
  final VoucherFilter selectedFilter;
  final bool isSearching;
  final String searchQuery;
  final ValueChanged<VoucherFilter>? onFilterChanged;
  final ValueChanged<String>? onSearchChanged;
  final ValueChanged<MikrotikVoucher>? onSelectVoucher;
  final Future<void> Function()? onPullRefresh;

  const VoucherBody({
    super.key,
    required this.vouchers,
    this.selectedFilter = VoucherFilter.all,
    this.isSearching = false,
    this.searchQuery = '',
    this.onFilterChanged,
    this.onSearchChanged,
    this.onSelectVoucher,
    this.onPullRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final filtered = vouchers.where((v) {
      final matchesFilter =
          selectedFilter == VoucherFilter.all || v.status == selectedFilter;
      final q = searchQuery.trim().toLowerCase();
      final matchesQuery = q.isEmpty ||
          v.code.toLowerCase().contains(q) ||
          v.profile.toLowerCase().contains(q);
      return matchesFilter && matchesQuery;
    }).toList();

    return RefreshIndicator(
      onRefresh: onPullRefresh ?? () async {},
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (isSearching) ...[
            TextField(
              autofocus: true,
              onChanged: onSearchChanged,
              decoration: const InputDecoration(
                hintText: 'Cari kode atau profil voucher...',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
          ],

          SegmentedButton<VoucherFilter>(
            segments: const [
              ButtonSegment(value: VoucherFilter.all, label: Text('Semua')),
              ButtonSegment(value: VoucherFilter.unused, label: Text('Ready')),
              ButtonSegment(value: VoucherFilter.active, label: Text('Dipakai')),
              ButtonSegment(value: VoucherFilter.expired, label: Text('Habis')),
            ],
            selected: {selectedFilter},
            onSelectionChanged: (set) {
              if (set.isNotEmpty) onFilterChanged?.call(set.first);
            },
          ),
          const SizedBox(height: 14),

          if (filtered.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: Center(child: Text('Tidak ada voucher yang cocok.')),
            )
          else
            ...filtered.map(
              (v) => Card(
                elevation: 0.5,
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  onTap: () => onSelectVoucher?.call(v),
                  leading: CircleAvatar(
                    backgroundImage:
                        (v.photoUrl != null && v.photoUrl!.isNotEmpty)
                            ? NetworkImage(v.photoUrl!)
                            : null,
                    child: (v.photoUrl == null || v.photoUrl!.isEmpty)
                        ? const Icon(Icons.confirmation_number)
                        : null,
                  ),
                  title: Text(
                    v.code,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontFamily: 'monospace',
                    ),
                  ),
                  subtitle: Text(
                    '${v.profile} • ${v.duration} • ${v.price}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: _StatusChip(status: v.status),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final VoucherFilter status;
  const _StatusChip({required this.status});

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (status) {
      VoucherFilter.unused => ('Ready', Colors.green),
      VoucherFilter.active => ('Dipakai', Colors.blue),
      VoucherFilter.expired => ('Habis', Colors.grey),
      VoucherFilter.all => ('All', Colors.teal),
    };

    return Chip(
      label: Text(label, style: const TextStyle(fontSize: 11)),
      visualDensity: VisualDensity.compact,
      side: BorderSide(color: color.withValues(alpha: 0.5)),
    );
  }
}
