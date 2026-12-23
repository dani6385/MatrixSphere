import 'package:flutter/material.dart';
import '../data/firewall_data.dart';

class FirewallBody extends StatelessWidget {
  final List<FirewallData> rules;
  final FirewallTableFilter tableFilter;
  final FirewallStatusFilter statusFilter;
  final bool isSearching;
  final String searchQuery;
  final ValueChanged<FirewallTableFilter>? onTableFilterChanged;
  final ValueChanged<FirewallStatusFilter>? onStatusFilterChanged;
  final ValueChanged<String>? onSearchChanged;
  final ValueChanged<FirewallData>? onSelectRule;
  final ValueChanged<FirewallData>? onToggleDisabled;
  final ValueChanged<FirewallData>? onResetCounters;
  final ValueChanged<FirewallData>? onDeleteRule;
  final Future<void> Function()? onPullRefresh;

  const FirewallBody({
    super.key,
    required this.rules,
    this.tableFilter = FirewallTableFilter.all,
    this.statusFilter = FirewallStatusFilter.all,
    this.isSearching = false,
    this.searchQuery = '',
    this.onTableFilterChanged,
    this.onStatusFilterChanged,
    this.onSearchChanged,
    this.onSelectRule,
    this.onToggleDisabled,
    this.onResetCounters,
    this.onDeleteRule,
    this.onPullRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final filtered = rules.where((item) {
      final matchesTable = switch (tableFilter) {
        FirewallTableFilter.all => true,
        FirewallTableFilter.filter => item.table == FirewallTable.filter,
        FirewallTableFilter.nat => item.table == FirewallTable.nat,
        FirewallTableFilter.mangle => item.table == FirewallTable.mangle,
        FirewallTableFilter.raw => item.table == FirewallTable.raw,
      };
      final matchesStatus = switch (statusFilter) {
        FirewallStatusFilter.all => true,
        FirewallStatusFilter.enabled => !item.isDisabled,
        FirewallStatusFilter.disabled => item.isDisabled,
      };
      final q = searchQuery.trim().toLowerCase();
      final matchesQuery = q.isEmpty ||
          item.chain.toLowerCase().contains(q) ||
          item.action.toLowerCase().contains(q) ||
          item.srcAddress.toLowerCase().contains(q) ||
          item.dstAddress.toLowerCase().contains(q) ||
          item.dstPort.toLowerCase().contains(q) ||
          item.comment.toLowerCase().contains(q);
      return matchesTable && matchesStatus && matchesQuery;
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
                hintText: 'Cari chain, action, IP, port, atau catatan...',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
          ],
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SegmentedButton<FirewallTableFilter>(
              segments: const [
                ButtonSegment(
                  value: FirewallTableFilter.all,
                  label: Text('Semua'),
                ),
                ButtonSegment(
                  value: FirewallTableFilter.filter,
                  label: Text('Filter'),
                ),
                ButtonSegment(
                  value: FirewallTableFilter.nat,
                  label: Text('NAT'),
                ),
                ButtonSegment(
                  value: FirewallTableFilter.mangle,
                  label: Text('Mangle'),
                ),
                ButtonSegment(
                  value: FirewallTableFilter.raw,
                  label: Text('Raw'),
                ),
              ],
              selected: {tableFilter},
              onSelectionChanged: (set) {
                if (set.isNotEmpty) onTableFilterChanged?.call(set.first);
              },
            ),
          ),
          const SizedBox(height: 10),
          SegmentedButton<FirewallStatusFilter>(
            segments: const [
              ButtonSegment(
                value: FirewallStatusFilter.all,
                label: Text('All Status'),
              ),
              ButtonSegment(
                value: FirewallStatusFilter.enabled,
                label: Text('Enabled'),
              ),
              ButtonSegment(
                value: FirewallStatusFilter.disabled,
                label: Text('Disabled'),
              ),
            ],
            selected: {statusFilter},
            onSelectionChanged: (set) {
              if (set.isNotEmpty) onStatusFilterChanged?.call(set.first);
            },
          ),
          const SizedBox(height: 14),
          if (filtered.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: Center(child: Text('Tidak ada firewall rule yang cocok.')),
            )
          else
            ...filtered.map(
              (rule) => Card(
                elevation: 0.5,
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  onTap: () => onSelectRule?.call(rule),
                  leading: CircleAvatar(
                    child: Icon(
                      _iconForAction(rule.action),
                      color: rule.isDisabled
                          ? Colors.grey
                          : _colorForAction(rule.action),
                    ),
                  ),
                  title: Text(
                    '${rule.table.name.toUpperCase()} • ${rule.chain} → ${rule.action}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: rule.isDisabled ? Colors.grey : null,
                    ),
                  ),
                  subtitle: Text(
                    '${rule.comment.isNotEmpty ? '${rule.comment} • ' : ''}${rule.bytes} / ${rule.packets} pkts',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'toggle') onToggleDisabled?.call(rule);
                      if (value == 'reset') onResetCounters?.call(rule);
                      if (value == 'delete') onDeleteRule?.call(rule);
                    },
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        value: 'toggle',
                        child: Text(
                          rule.isDisabled ? 'Enable Rule' : 'Disable Rule',
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'reset',
                        child: Text('Reset Counters'),
                      ),
                      if (!rule.isDynamic)
                        const PopupMenuItem(
                          value: 'delete',
                          child: Text('Hapus Rule'),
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

  IconData _iconForAction(String action) {
    final a = action.toLowerCase();
    if (a.contains('drop') || a.contains('reject')) return Icons.block;
    if (a.contains('masquerade') || a.contains('nat')) return Icons.alt_route;
    if (a.contains('fasttrack')) return Icons.bolt;
    return Icons.verified_user_outlined;
  }

  Color _colorForAction(String action) {
    final a = action.toLowerCase();
    if (a.contains('drop') || a.contains('reject')) return Colors.redAccent;
    if (a.contains('masquerade') || a.contains('nat')) return Colors.blue;
    if (a.contains('fasttrack')) return Colors.amber.shade800;
    return Colors.green;
  }
}
