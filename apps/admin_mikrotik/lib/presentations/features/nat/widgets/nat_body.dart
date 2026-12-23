import 'package:flutter/material.dart';
import '../data/nat_data.dart';

class NatBody extends StatelessWidget {
  final List<NatData> rules;
  final NatChainFilter chainFilter;
  final NatStatusFilter statusFilter;
  final bool isSearching;
  final String searchQuery;
  final ValueChanged<NatChainFilter>? onChainFilterChanged;
  final ValueChanged<NatStatusFilter>? onStatusFilterChanged;
  final ValueChanged<String>? onSearchChanged;
  final ValueChanged<NatData>? onSelectRule;
  final ValueChanged<NatData>? onToggleDisabled;
  final ValueChanged<NatData>? onResetCounters;
  final ValueChanged<NatData>? onDeleteRule;
  final Future<void> Function()? onPullRefresh;

  const NatBody({
    super.key,
    required this.rules,
    this.chainFilter = NatChainFilter.all,
    this.statusFilter = NatStatusFilter.all,
    this.isSearching = false,
    this.searchQuery = '',
    this.onChainFilterChanged,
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
      final matchesChain = switch (chainFilter) {
        NatChainFilter.all => true,
        NatChainFilter.srcnat => item.chain == NatChain.srcnat,
        NatChainFilter.dstnat => item.chain == NatChain.dstnat,
      };
      final matchesStatus = switch (statusFilter) {
        NatStatusFilter.all => true,
        NatStatusFilter.enabled => !item.isDisabled,
        NatStatusFilter.disabled => item.isDisabled,
      };
      final q = searchQuery.trim().toLowerCase();
      final matchesQuery = q.isEmpty ||
          item.action.toLowerCase().contains(q) ||
          item.srcAddress.toLowerCase().contains(q) ||
          item.dstAddress.toLowerCase().contains(q) ||
          item.dstPort.toLowerCase().contains(q) ||
          item.toAddresses.toLowerCase().contains(q) ||
          item.inInterface.toLowerCase().contains(q) ||
          item.outInterface.toLowerCase().contains(q) ||
          item.comment.toLowerCase().contains(q);
      return matchesChain && matchesStatus && matchesQuery;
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
                hintText: 'Cari chain, action, IP, port, interface, atau catatan...',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
          ],
          SegmentedButton<NatChainFilter>(
            segments: const [
              ButtonSegment(value: NatChainFilter.all, label: Text('Semua')),
              ButtonSegment(value: NatChainFilter.srcnat, label: Text('srcnat')),
              ButtonSegment(value: NatChainFilter.dstnat, label: Text('dstnat')),
            ],
            selected: {chainFilter},
            onSelectionChanged: (set) {
              if (set.isNotEmpty) onChainFilterChanged?.call(set.first);
            },
          ),
          const SizedBox(height: 10),
          SegmentedButton<NatStatusFilter>(
            segments: const [
              ButtonSegment(value: NatStatusFilter.all, label: Text('All Status')),
              ButtonSegment(value: NatStatusFilter.enabled, label: Text('Enabled')),
              ButtonSegment(
                value: NatStatusFilter.disabled,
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
              child: Center(child: Text('Tidak ada NAT rule yang cocok.')),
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
                          : (rule.chain == NatChain.srcnat
                              ? Colors.blue
                              : Colors.teal),
                    ),
                  ),
                  title: Text(
                    '${rule.chain.name} → ${rule.action}${rule.dstPort.isNotEmpty ? ' :${rule.dstPort}' : ''}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: rule.isDisabled ? Colors.grey : null,
                    ),
                  ),
                  subtitle: Text(
                    '${_targetSummary(rule)} • ${rule.bytes} / ${rule.packets} pkts',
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

  String _targetSummary(NatData rule) {
    if (rule.toAddresses.isNotEmpty) {
      return '→ ${rule.toAddresses}${rule.toPorts.isNotEmpty ? ':${rule.toPorts}' : ''}';
    }
    if (rule.outInterface.isNotEmpty) return 'out: ${rule.outInterface}';
    if (rule.inInterface.isNotEmpty) return 'in: ${rule.inInterface}';
    return rule.comment.isNotEmpty ? rule.comment : 'any';
  }

  IconData _iconForAction(String action) {
    final a = action.toLowerCase();
    if (a.contains('masquerade')) return Icons.public;
    if (a.contains('dst-nat')) return Icons.call_received;
    if (a.contains('src-nat')) return Icons.call_made;
    if (a.contains('redirect')) return Icons.alt_route;
    return Icons.swap_horiz;
  }
}
