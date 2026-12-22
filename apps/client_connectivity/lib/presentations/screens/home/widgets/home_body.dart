import 'package:flutter/material.dart';

class ClientConnectSummary {
  const ClientConnectSummary({
    required this.activeClients,
    required this.pendingRequests,
    required this.connectedSessions,
  });

  final int activeClients;
  final int pendingRequests;
  final int connectedSessions;
}

class HomeBody extends StatelessWidget {
  const HomeBody({
    super.key,
    required this.summary,
    this.searchController,
    this.onSearchChanged,
    this.onRefresh,
    this.onQuickActionTap,
  });

  final ClientConnectSummary summary;
  final TextEditingController? searchController;
  final ValueChanged<String>? onSearchChanged;
  final Future<void> Function()? onRefresh;
  final ValueChanged<String>? onQuickActionTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final content = ListView(
      padding: const EdgeInsets.all(16),
      children: [
        TextField(
          controller: searchController,
          onChanged: onSearchChanged,
          decoration: InputDecoration(
            hintText: 'Cari klien, ID koneksi, atau status...',
            prefixIcon: const Icon(Icons.search_rounded),
            filled: true,
            fillColor: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _StatCard(
                label: 'Klien Aktif',
                value: '${summary.activeClients}',
                icon: Icons.groups_rounded,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatCard(
                label: 'Menunggu',
                value: '${summary.pendingRequests}',
                icon: Icons.hourglass_top_rounded,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatCard(
                label: 'Terhubung',
                value: '${summary.connectedSessions}',
                icon: Icons.link_rounded,
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Text(
          'Aksi Cepat',
          style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            _ActionChipTile(
              icon: Icons.person_add_alt_1_rounded,
              label: 'Tambah Klien',
              onTap: () => onQuickActionTap?.call('add_client'),
            ),
            _ActionChipTile(
              icon: Icons.sync_rounded,
              label: 'Sinkronisasi',
              onTap: () => onQuickActionTap?.call('sync'),
            ),
            _ActionChipTile(
              icon: Icons.history_rounded,
              label: 'Log Aktivitas',
              onTap: () => onQuickActionTap?.call('logs'),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Text(
          'Aktivitas Terbaru',
          style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 10),
        ...List.generate(
          4,
          (index) => Card(
            margin: const EdgeInsets.only(bottom: 10),
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(color: theme.colorScheme.outlineVariant),
            ),
            child: ListTile(
              leading: CircleAvatar(
                child: Text('K${index + 1}'),
              ),
              title: Text('Koneksi Klien #${100 + index}'),
              subtitle: const Text('Status sinkronisasi normal • Client Connect'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => onQuickActionTap?.call('detail_${100 + index}'),
            ),
          ),
        ),
      ],
    );

    if (onRefresh == null) return content;

    return RefreshIndicator(
      onRefresh: onRefresh!,
      child: content,
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: theme.colorScheme.primary),
          const SizedBox(height: 8),
          Text(
            value,
            style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionChipTile extends StatelessWidget {
  const _ActionChipTile({
    required this.icon,
    required this.label,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      avatar: Icon(icon, size: 18),
      label: Text(label),
      onPressed: onTap,
    );
  }
}
