import 'package:flutter/material.dart';
import '../data/hotspot_data.dart';

class HotspotBody extends StatelessWidget {
  final List<HotspotData> users;
  final HotspotSessionFilter selectedFilter;
  final bool isSearching;
  final String searchQuery;
  final ValueChanged<HotspotSessionFilter>? onFilterChanged;
  final ValueChanged<String>? onSearchChanged;
  final ValueChanged<HotspotData>? onSelectUser;
  final ValueChanged<HotspotData>? onDisconnectUser;
  final ValueChanged<HotspotData>? onToggleBlockMac;
  final Future<void> Function()? onPullRefresh;

  const HotspotBody({
    super.key,
    required this.users,
    this.selectedFilter = HotspotSessionFilter.all,
    this.isSearching = false,
    this.searchQuery = '',
    this.onFilterChanged,
    this.onSearchChanged,
    this.onSelectUser,
    this.onDisconnectUser,
    this.onToggleBlockMac,
    this.onPullRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final filtered = users.where((item) {
      final matchesFilter = switch (selectedFilter) {
        HotspotSessionFilter.all => true,
        HotspotSessionFilter.active =>
          item.isActive && !item.isBlocked && !item.isDisabled,
        HotspotSessionFilter.blocked => item.isBlocked,
        HotspotSessionFilter.disabled => item.isDisabled,
      };
      final q = searchQuery.trim().toLowerCase();
      final matchesQuery = q.isEmpty ||
          item.user.toLowerCase().contains(q) ||
          item.address.toLowerCase().contains(q) ||
          item.macAddress.toLowerCase().contains(q) ||
          item.profile.toLowerCase().contains(q) ||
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
                hintText: 'Cari user, IP, MAC, profile, atau catatan...',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
          ],
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SegmentedButton<HotspotSessionFilter>(
              segments: const [
                ButtonSegment(
                  value: HotspotSessionFilter.all,
                  label: Text('Semua'),
                ),
                ButtonSegment(
                  value: HotspotSessionFilter.active,
                  label: Text('Active'),
                ),
                ButtonSegment(
                  value: HotspotSessionFilter.blocked,
                  label: Text('Blocked'),
                ),
                ButtonSegment(
                  value: HotspotSessionFilter.disabled,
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
              child: Center(child: Text('Tidak ada user Hotspot yang cocok.')),
            )
          else
            ...filtered.map(
              (item) => Card(
                elevation: 0.5,
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  onTap: () => onSelectUser?.call(item),
                  leading: CircleAvatar(
                    child: Icon(
                      item.isDisabled
                          ? Icons.block
                          : (item.isBlocked
                              ? Icons.gpp_bad_outlined
                              : Icons.wifi_tethering),
                      color: item.isDisabled
                          ? Colors.grey
                          : (item.isBlocked ? Colors.redAccent : Colors.green),
                    ),
                  ),
                  title: Text(
                    item.user,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    '${item.address} • ${item.profile} • RX ${item.rxRate} / TX ${item.txRate}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'block') onToggleBlockMac?.call(item);
                      if (value == 'kick') onDisconnectUser?.call(item);
                    },
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        value: 'block',
                        child: Text(
                          item.isBlocked ? 'Unblock MAC' : 'Block MAC',
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'kick',
                        child: Text('Putuskan Sesi (Kick)'),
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
