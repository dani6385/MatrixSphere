import 'package:flutter/material.dart';
import '../data/bridge_data.dart';

class BridgeBody extends StatelessWidget {
  final List<BridgeData> bridges;
  final BridgeFilter selectedFilter;
  final bool isSearching;
  final String searchQuery;
  final ValueChanged<BridgeFilter>? onFilterChanged;
  final ValueChanged<String>? onSearchChanged;
  final ValueChanged<BridgeData>? onSelectBridge;
  final ValueChanged<BridgeData>? onToggleDisabled;
  final ValueChanged<BridgeData>? onResetCounters;
  final ValueChanged<BridgeData>? onDeleteBridge;
  final Future<void> Function()? onPullRefresh;

  const BridgeBody({
    super.key,
    required this.bridges,
    this.selectedFilter = BridgeFilter.all,
    this.isSearching = false,
    this.searchQuery = '',
    this.onFilterChanged,
    this.onSearchChanged,
    this.onSelectBridge,
    this.onToggleDisabled,
    this.onResetCounters,
    this.onDeleteBridge,
    this.onPullRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final filtered = bridges.where((item) {
      final matchesFilter = switch (selectedFilter) {
        BridgeFilter.all => true,
        BridgeFilter.running => item.isRunning && !item.isDisabled,
        BridgeFilter.vlanFiltered => item.vlanFiltering,
        BridgeFilter.disabled => item.isDisabled,
      };
      final q = searchQuery.trim().toLowerCase();
      final matchesQuery = q.isEmpty ||
          item.name.toLowerCase().contains(q) ||
          item.macAddress.toLowerCase().contains(q) ||
          item.protocolMode.toLowerCase().contains(q) ||
          item.ports.any((p) => p.toLowerCase().contains(q)) ||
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
                hintText: 'Cari nama bridge, MAC, port, atau catatan...',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
          ],
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SegmentedButton<BridgeFilter>(
              segments: const [
                ButtonSegment(value: BridgeFilter.all, label: Text('Semua')),
                ButtonSegment(
                  value: BridgeFilter.running,
                  label: Text('Running'),
                ),
                ButtonSegment(
                  value: BridgeFilter.vlanFiltered,
                  label: Text('VLAN Filter'),
                ),
                ButtonSegment(
                  value: BridgeFilter.disabled,
                  label: Text('Disabled'),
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
              child: Center(child: Text('Tidak ada bridge yang cocok.')),
            )
          else
            ...filtered.map(
              (bridge) => Card(
                elevation: 0.5,
                margin: const EdgeInsets.only(bottom: 10),
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ListTile(
                        onTap: () => onSelectBridge?.call(bridge),
                        leading: CircleAvatar(
                          child: Icon(
                            Icons.hub_outlined,
                            color: bridge.isDisabled
                                ? Colors.grey
                                : (bridge.isRunning ? Colors.green : Colors.orange),
                          ),
                        ),
                        title: Text(
                          bridge.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          '${bridge.protocolMode.toUpperCase()} • MTU ${bridge.mtu} • RX ${bridge.rxRate} / TX ${bridge.txRate}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: PopupMenuButton<String>(
                          onSelected: (value) {
                            if (value == 'toggle') onToggleDisabled?.call(bridge);
                            if (value == 'reset') onResetCounters?.call(bridge);
                            if (value == 'delete') onDeleteBridge?.call(bridge);
                          },
                          itemBuilder: (_) => [
                            PopupMenuItem(
                              value: 'toggle',
                              child: Text(
                                bridge.isDisabled
                                    ? 'Enable Bridge'
                                    : 'Disable Bridge',
                              ),
                            ),
                            const PopupMenuItem(
                              value: 'reset',
                              child: Text('Reset Counters'),
                            ),
                            const PopupMenuItem(
                              value: 'delete',
                              child: Text('Hapus Bridge'),
                            ),
                          ],
                        ),
                      ),
                      if (bridge.ports.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: bridge.ports
                                .map(
                                  (port) => Chip(
                                    label: Text(
                                      port,
                                      style: const TextStyle(fontSize: 11),
                                    ),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                )
                                .toList(),
                          ),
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
