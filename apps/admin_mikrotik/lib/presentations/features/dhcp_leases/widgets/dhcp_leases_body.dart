import 'package:flutter/material.dart';
import '../data/dhcp_leases_data.dart';

class DhcpLeasesBody extends StatelessWidget {
  final List<DhcpLeaseData> leases;
  final DhcpLeaseFilter selectedFilter;
  final bool isSearching;
  final String searchQuery;
  final ValueChanged<DhcpLeaseFilter>? onFilterChanged;
  final ValueChanged<String>? onSearchChanged;
  final ValueChanged<DhcpLeaseData>? onSelectLease;
  final ValueChanged<DhcpLeaseData>? onMakeStatic;
  final ValueChanged<DhcpLeaseData>? onToggleBlock;
  final ValueChanged<DhcpLeaseData>? onToggleDisabled;
  final ValueChanged<DhcpLeaseData>? onDeleteLease;
  final Future<void> Function()? onPullRefresh;

  const DhcpLeasesBody({
    super.key,
    required this.leases,
    this.selectedFilter = DhcpLeaseFilter.all,
    this.isSearching = false,
    this.searchQuery = '',
    this.onFilterChanged,
    this.onSearchChanged,
    this.onSelectLease,
    this.onMakeStatic,
    this.onToggleBlock,
    this.onToggleDisabled,
    this.onDeleteLease,
    this.onPullRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final filtered = leases.where((item) {
      final matchesFilter = switch (selectedFilter) {
        DhcpLeaseFilter.all => true,
        DhcpLeaseFilter.bound =>
          !item.isBlocked && !item.isDisabled && item.status == 'bound',
        DhcpLeaseFilter.staticLease => !item.isDynamic,
        DhcpLeaseFilter.waiting => item.status == 'waiting',
        DhcpLeaseFilter.blocked => item.isBlocked || item.status == 'blocked',
      };
      final q = searchQuery.trim().toLowerCase();
      final matchesQuery = q.isEmpty ||
          item.address.toLowerCase().contains(q) ||
          item.macAddress.toLowerCase().contains(q) ||
          item.hostName.toLowerCase().contains(q) ||
          item.server.toLowerCase().contains(q) ||
          item.comment.toLowerCase().contains(q);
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
                hintText: 'Cari IP, MAC, hostname, server, atau catatan...',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
          ],
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SegmentedButton<DhcpLeaseFilter>(
              segments: const [
                ButtonSegment(value: DhcpLeaseFilter.all, label: Text('Semua')),
                ButtonSegment(value: DhcpLeaseFilter.bound, label: Text('Bound')),
                ButtonSegment(
                  value: DhcpLeaseFilter.staticLease,
                  label: Text('Static'),
                ),
                ButtonSegment(
                  value: DhcpLeaseFilter.waiting,
                  label: Text('Waiting'),
                ),
                ButtonSegment(
                  value: DhcpLeaseFilter.blocked,
                  label: Text('Blocked'),
                ),
              ],
              selected: {selectedFilter},
              onSelectionChanged: (set) {
                if (set.isNotEmpty) onFilterChanged?.call(set.first);
              },
            ),
          ),
          const SizedBox(height: 14),
          if (filtered.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: Center(child: Text('Tidak ada DHCP lease yang cocok.')),
            )
          else
            ...filtered.map(
              (lease) => Card(
                elevation: 0.5,
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  onTap: () => onSelectLease?.call(lease),
                  leading: CircleAvatar(
                    child: Icon(
                      lease.isDisabled
                          ? Icons.pause_circle_outline
                          : (lease.isBlocked
                              ? Icons.block
                              : (lease.isDynamic
                                  ? Icons.lan_outlined
                                  : Icons.push_pin_outlined)),
                      color: lease.isDisabled
                          ? Colors.grey
                          : (lease.isBlocked
                              ? Colors.redAccent
                              : (lease.isDynamic ? Colors.blue : Colors.green)),
                    ),
                  ),
                  title: Text(
                    '${lease.address} • ${lease.hostName}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    '${lease.macAddress} • ${lease.server} • ${lease.isDynamic ? 'exp ${lease.expiresAfter}' : 'STATIC'}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'static') onMakeStatic?.call(lease);
                      if (value == 'block') onToggleBlock?.call(lease);
                      if (value == 'disable') onToggleDisabled?.call(lease);
                      if (value == 'delete') onDeleteLease?.call(lease);
                    },
                    itemBuilder: (_) => [
                      if (lease.isDynamic)
                        const PopupMenuItem(
                          value: 'static',
                          child: Text('Jadikan Static'),
                        ),
                      PopupMenuItem(
                        value: 'block',
                        child: Text(
                          lease.isBlocked ? 'Unblock MAC' : 'Block MAC',
                        ),
                      ),
                      PopupMenuItem(
                        value: 'disable',
                        child: Text(
                          lease.isDisabled ? 'Enable Lease' : 'Disable Lease',
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'delete',
                        child: Text('Hapus Lease'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
