import 'package:flutter/material.dart';

enum MemberFilter { all, active, isolated }

class MikrotikMember {
  final String id;
  final String name;
  final String service;
  final String ipAddress;
  final String macAddress;
  final String profile;
  final bool isOnline;
  final bool isIsolated;
  final String trafficSummary;
  final String? photoUrl;

  const MikrotikMember({
    required this.id,
    required this.name,
    required this.service,
    required this.ipAddress,
    required this.macAddress,
    required this.profile,
    required this.isOnline,
    this.isIsolated = false,
    this.trafficSummary = '0M / 0M',
    this.photoUrl,
  });
}

class MemberBody extends StatelessWidget {
  final List<MikrotikMember> members;
  final MemberFilter selectedFilter;
  final bool isSearching;
  final String searchQuery;
  final ValueChanged<MemberFilter>? onFilterChanged;
  final ValueChanged<String>? onSearchChanged;
  final ValueChanged<MikrotikMember>? onSelectMember;
  final Future<void> Function()? onPullRefresh;

  const MemberBody({
    super.key,
    required this.members,
    this.selectedFilter = MemberFilter.all,
    this.isSearching = false,
    this.searchQuery = '',
    this.onFilterChanged,
    this.onSearchChanged,
    this.onSelectMember,
    this.onPullRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final filtered = members.where((m) {
      final matchesFilter = switch (selectedFilter) {
        MemberFilter.all => true,
        MemberFilter.active => m.isOnline && !m.isIsolated,
        MemberFilter.isolated => m.isIsolated,
      };
      final q = searchQuery.trim().toLowerCase();
      final matchesQuery = q.isEmpty ||
          m.name.toLowerCase().contains(q) ||
          m.ipAddress.toLowerCase().contains(q) ||
          m.macAddress.toLowerCase().contains(q);
      return matchesFilter && matchesQuery;
    }).toList();

    return RefreshIndicator(
      onRefresh: onPullRefresh ?? () async {},
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          16,
          16,
          16,
          110 + MediaQuery.viewPaddingOf(context).bottom,
        ),
        children: [
          if (isSearching) ...[
            TextField(
              autofocus: true,
              onChanged: onSearchChanged,
              decoration: const InputDecoration(
                hintText: 'Cari nama, IP, atau MAC member...',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
          ],

          SegmentedButton<MemberFilter>(
            segments: const [
              ButtonSegment(value: MemberFilter.all, label: Text('Semua')),
              ButtonSegment(value: MemberFilter.active, label: Text('Aktif')),
              ButtonSegment(value: MemberFilter.isolated, label: Text('Isolir')),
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
              child: Center(child: Text('Tidak ada member yang cocok.')),
            )
          else
            ...filtered.map(
              (member) => Card(
                elevation: 0.5,
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  onTap: () => onSelectMember?.call(member),
                  leading: CircleAvatar(
                    backgroundImage:
                        (member.photoUrl != null && member.photoUrl!.isNotEmpty)
                            ? NetworkImage(member.photoUrl!)
                            : null,
                    child: (member.photoUrl == null || member.photoUrl!.isEmpty)
                        ? const Icon(Icons.person)
                        : null,
                  ),
                  title: Text(
                    member.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    '${member.service} • ${member.ipAddress} • ${member.profile}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Icon(
                        Icons.circle,
                        size: 10,
                        color: member.isIsolated
                            ? Colors.orange
                            : (member.isOnline ? Colors.green : Colors.grey),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        member.trafficSummary,
                        style: const TextStyle(fontSize: 11),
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
