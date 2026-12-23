import 'package:flutter/material.dart';
import '../data/interface_data.dart';

class InterfaceBody extends StatelessWidget {
  final List<InterfaceData> interfaces;
  final InterfaceTypeFilter typeFilter;
  final InterfaceStateFilter stateFilter;
  final bool isSearching;
  final String searchQuery;
  final ValueChanged<InterfaceTypeFilter>? onTypeFilterChanged;
  final ValueChanged<InterfaceStateFilter>? onStateFilterChanged;
  final ValueChanged<String>? onSearchChanged;
  final ValueChanged<InterfaceData>? onSelectInterface;
  final ValueChanged<InterfaceData>? onToggleDisabled;
  final ValueChanged<InterfaceData>? onResetCounters;
  final Future<void> Function()? onPullRefresh;

  const InterfaceBody({
    super.key,
    required this.interfaces,
    this.typeFilter = InterfaceTypeFilter.all,
    this.stateFilter = InterfaceStateFilter.all,
    this.isSearching = false,
    this.searchQuery = '',
    this.onTypeFilterChanged,
    this.onStateFilterChanged,
    this.onSearchChanged,
    this.onSelectInterface,
    this.onToggleDisabled,
    this.onResetCounters,
    this.onPullRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final filtered = interfaces.where((item) {
      final matchesType = switch (typeFilter) {
        InterfaceTypeFilter.all => true,
        InterfaceTypeFilter.ether => item.type == InterfaceType.ether,
        InterfaceTypeFilter.wlan => item.type == InterfaceType.wlan,
        InterfaceTypeFilter.vlan => item.type == InterfaceType.vlan,
        InterfaceTypeFilter.sfp => item.type == InterfaceType.sfp,
        InterfaceTypeFilter.pppoe => item.type == InterfaceType.pppoe,
      };
      final matchesState = switch (stateFilter) {
        InterfaceStateFilter.all => true,
        InterfaceStateFilter.running => item.isRunning && !item.isDisabled,
        InterfaceStateFilter.disabled => item.isDisabled,
      };
      final q = searchQuery.trim().toLowerCase();
      final matchesQuery = q.isEmpty ||
          item.name.toLowerCase().contains(q) ||
          item.macAddress.toLowerCase().contains(q) ||
          item.comment.toLowerCase().contains(q);
      return matchesType && matchesState && matchesQuery;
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
                hintText: 'Cari nama interface, MAC, atau catatan...',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
          ],
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SegmentedButton<InterfaceTypeFilter>(
              segments: const [
                ButtonSegment(
                  value: InterfaceTypeFilter.all,
                  label: Text('Semua'),
                ),
                ButtonSegment(
                  value: InterfaceTypeFilter.ether,
                  label: Text('Ether'),
                ),
                ButtonSegment(
                  value: InterfaceTypeFilter.wlan,
                  label: Text('WLAN'),
                ),
                ButtonSegment(
                  value: InterfaceTypeFilter.vlan,
                  label: Text('VLAN'),
                ),
                ButtonSegment(
                  value: InterfaceTypeFilter.sfp,
                  label: Text('SFP'),
                ),
                ButtonSegment(
                  value: InterfaceTypeFilter.pppoe,
                  label: Text('PPPoE'),
                ),
              ],
              selected: {typeFilter},
              onSelectionChanged: (set) {
                if (set.isNotEmpty) onTypeFilterChanged?.call(set.first);
              },
            ),
          ),
          const SizedBox(height: 10),
          SegmentedButton<InterfaceStateFilter>(
            segments: const [
              ButtonSegment(
                value: InterfaceStateFilter.all,
                label: Text('All Status'),
              ),
              ButtonSegment(
                value: InterfaceStateFilter.running,
                label: Text('Running'),
              ),
              ButtonSegment(
                value: InterfaceStateFilter.disabled,
                label: Text('Disabled'),
              ),
            ],
            selected: {stateFilter},
            onSelectionChanged: (set) {
              if (set.isNotEmpty) onStateFilterChanged?.call(set.first);
            },
          ),
          const SizedBox(height: 14),
          if (filtered.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: Center(child: Text('Tidak ada interface yang cocok.')),
            )
          else
            ...filtered.map(
              (item) => Card(
                elevation: 0.5,
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  onTap: () => onSelectInterface?.call(item),
                  leading: CircleAvatar(
                    child: Icon(
                      _iconForType(item.type),
                      color: item.isDisabled
                          ? Colors.grey
                          : (item.isRunning ? Colors.green : Colors.orange),
                    ),
                  ),
                  title: Text(
                    item.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    'RX ${item.rxRate} / TX ${item.txRate} • MTU ${item.mtu} • ${item.linkSpeed}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'toggle') onToggleDisabled?.call(item);
                      if (value == 'reset') onResetCounters?.call(item);
                    },
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        value: 'toggle',
                        child: Text(
                          item.isDisabled
                              ? 'Enable Interface'
                              : 'Disable Interface',
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'reset',
                        child: Text('Reset Counters'),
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

  IconData _iconForType(InterfaceType type) {
    return switch (type) {
      InterfaceType.ether => Icons.settings_ethernet,
      InterfaceType.wlan => Icons.wifi,
      InterfaceType.vlan => Icons.layers_outlined,
      InterfaceType.sfp => Icons.cable,
      InterfaceType.pppoe => Icons.lan_outlined,
      InterfaceType.other => Icons.device_hub,
    };
  }
}
