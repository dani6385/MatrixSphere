import 'package:flutter/material.dart';
import '../data/pppoe_data.dart';

class PppoeBody extends StatelessWidget {
  final List<PppoeData> sessions;
  final PppoeSessionFilter selectedFilter;
  final bool isSearching;
  final String searchQuery;
  final ValueChanged<PppoeSessionFilter>? onFilterChanged;
  final ValueChanged<String>? onSearchChanged;
  final ValueChanged<PppoeData>? onSelectSession;
  final ValueChanged<PppoeData>? onDisconnectSession;
  final ValueChanged<PppoeData>? onToggleIsolate;
  final Future<void> Function()? onPullRefresh;

  const PppoeBody({
    super.key,
    required this.sessions,
    this.selectedFilter = PppoeSessionFilter.all,
    this.isSearching = false,
    this.searchQuery = '',
    this.onFilterChanged,
    this.onSearchChanged,
    this.onSelectSession,
    this.onDisconnectSession,
    this.onToggleIsolate,
    this.onPullRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final filtered = sessions.where((item) {
      final matchesFilter = switch (selectedFilter) {
        PppoeSessionFilter.all => true,
        PppoeSessionFilter.running =>
          item.isRunning && !item.isIsolated && !item.isDisabled,
        PppoeSessionFilter.isolated => item.isIsolated,
        PppoeSessionFilter.disabled => item.isDisabled,
      };
      final q = searchQuery.trim().toLowerCase();
      final matchesQuery = q.isEmpty ||
          item.name.toLowerCase().contains(q) ||
          item.profile.toLowerCase().contains(q) ||
          item.remoteAddress.toLowerCase().contains(q) ||
          item.callerId.toLowerCase().contains(q) ||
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
                hintText: 'Cari username, profile, IP, MAC, atau catatan...',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
          ],
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SegmentedButton<PppoeSessionFilter>(
              segments: const [
                ButtonSegment(
                  value: PppoeSessionFilter.all,
                  label: Text('Semua'),
                ),
                ButtonSegment(
                  value: PppoeSessionFilter.running,
                  label: Text('Running'),
                ),
                ButtonSegment(
                  value: PppoeSessionFilter.isolated,
                  label: Text('Isolir'),
                ),
                ButtonSegment(
                  value: PppoeSessionFilter.disabled,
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
              child: Center(child: Text('Tidak ada sesi PPPoE yang cocok.')),
            )
          else
            ...filtered.map(
              (session) => Card(
                elevation: 0.5,
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  onTap: () => onSelectSession?.call(session),
                  leading: CircleAvatar(
                    child: Icon(
                      session.isDisabled
                          ? Icons.block
                          : (session.isIsolated
                              ? Icons.pause_circle_outline
                              : Icons.cable),
                      color: session.isDisabled
                          ? Colors.grey
                          : (session.isIsolated ? Colors.orange : Colors.green),
                    ),
                  ),
                  title: Text(
                    session.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    '${session.remoteAddress} • ${session.profile} • RX ${session.rxRate} / TX ${session.txRate}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'isolate') onToggleIsolate?.call(session);
                      if (value == 'kick') onDisconnectSession?.call(session);
                    },
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        value: 'isolate',
                        child: Text(
                          session.isIsolated ? 'Buka Isolir' : 'Isolir Sesi',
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
