import 'package:flutter/material.dart';
import '../data/secrets_data.dart';

class SecretsBody extends StatelessWidget {
  final List<SecretData> secrets;
  final SecretServiceFilter serviceFilter;
  final SecretStatusFilter statusFilter;
  final bool isSearching;
  final String searchQuery;
  final ValueChanged<SecretServiceFilter>? onServiceFilterChanged;
  final ValueChanged<SecretStatusFilter>? onStatusFilterChanged;
  final ValueChanged<String>? onSearchChanged;
  final ValueChanged<SecretData>? onSelectSecret;
  final ValueChanged<SecretData>? onToggleDisabled;
  final ValueChanged<SecretData>? onToggleIsolate;
  final ValueChanged<SecretData>? onDeleteSecret;
  final Future<void> Function()? onPullRefresh;

  const SecretsBody({
    super.key,
    required this.secrets,
    this.serviceFilter = SecretServiceFilter.all,
    this.statusFilter = SecretStatusFilter.all,
    this.isSearching = false,
    this.searchQuery = '',
    this.onServiceFilterChanged,
    this.onStatusFilterChanged,
    this.onSearchChanged,
    this.onSelectSecret,
    this.onToggleDisabled,
    this.onToggleIsolate,
    this.onDeleteSecret,
    this.onPullRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final filtered = secrets.where((item) {
      final svc = item.service.toLowerCase();
      final matchesService = switch (serviceFilter) {
        SecretServiceFilter.all => true,
        SecretServiceFilter.pppoe => svc == 'pppoe',
        SecretServiceFilter.l2tp => svc == 'l2tp',
        SecretServiceFilter.pptp => svc == 'pptp',
        SecretServiceFilter.ovpn => svc == 'ovpn',
        SecretServiceFilter.any => svc == 'any',
      };
      final matchesStatus = switch (statusFilter) {
        SecretStatusFilter.all => true,
        SecretStatusFilter.enabled => !item.isDisabled && !item.isIsolated,
        SecretStatusFilter.isolated => item.isIsolated,
        SecretStatusFilter.disabled => item.isDisabled,
      };
      final q = searchQuery.trim().toLowerCase();
      final matchesQuery = q.isEmpty ||
          item.name.toLowerCase().contains(q) ||
          item.profile.toLowerCase().contains(q) ||
          item.remoteAddress.toLowerCase().contains(q) ||
          item.comment.toLowerCase().contains(q);
      return matchesService && matchesStatus && matchesQuery;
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
                hintText: 'Cari nama secret, profile, IP, atau catatan...',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
          ],
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SegmentedButton<SecretServiceFilter>(
              segments: const [
                ButtonSegment(
                  value: SecretServiceFilter.all,
                  label: Text('Semua'),
                ),
                ButtonSegment(
                  value: SecretServiceFilter.pppoe,
                  label: Text('PPPoE'),
                ),
                ButtonSegment(
                  value: SecretServiceFilter.l2tp,
                  label: Text('L2TP'),
                ),
                ButtonSegment(
                  value: SecretServiceFilter.pptp,
                  label: Text('PPTP'),
                ),
                ButtonSegment(
                  value: SecretServiceFilter.ovpn,
                  label: Text('OVPN'),
                ),
                ButtonSegment(
                  value: SecretServiceFilter.any,
                  label: Text('Any'),
                ),
              ],
              selected: {serviceFilter},
              onSelectionChanged: (set) {
                if (set.isNotEmpty) onServiceFilterChanged?.call(set.first);
              },
            ),
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SegmentedButton<SecretStatusFilter>(
              segments: const [
                ButtonSegment(
                  value: SecretStatusFilter.all,
                  label: Text('All Status'),
                ),
                ButtonSegment(
                  value: SecretStatusFilter.enabled,
                  label: Text('Aktif'),
                ),
                ButtonSegment(
                  value: SecretStatusFilter.isolated,
                  label: Text('Isolir'),
                ),
                ButtonSegment(
                  value: SecretStatusFilter.disabled,
                  label: Text('Disabled'),
                ),
              ],
              selected: {statusFilter},
              onSelectionChanged: (set) {
                if (set.isNotEmpty) onStatusFilterChanged?.call(set.first);
              },
            ),
          ),
          const SizedBox(height: 14),
          if (filtered.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: Center(child: Text('Tidak ada secret yang cocok.')),
            )
          else
            ...filtered.map(
              (secret) => Card(
                elevation: 0.5,
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  onTap: () => onSelectSecret?.call(secret),
                  leading: CircleAvatar(
                    child: Icon(
                      secret.isDisabled
                          ? Icons.block
                          : (secret.isIsolated
                              ? Icons.pause_circle_outline
                              : Icons.vpn_key_outlined),
                      color: secret.isDisabled
                          ? Colors.grey
                          : (secret.isIsolated ? Colors.orange : Colors.blue),
                    ),
                  ),
                  title: Text(
                    secret.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    '${secret.service.toUpperCase()} • ${secret.profile} • ${secret.remoteAddress}${secret.comment.isNotEmpty ? ' • ${secret.comment}' : ''}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'toggle') onToggleDisabled?.call(secret);
                      if (value == 'isolate') onToggleIsolate?.call(secret);
                      if (value == 'delete') onDeleteSecret?.call(secret);
                    },
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        value: 'toggle',
                        child: Text(
                          secret.isDisabled ? 'Enable Secret' : 'Disable Secret',
                        ),
                      ),
                      PopupMenuItem(
                        value: 'isolate',
                        child: Text(
                          secret.isIsolated ? 'Buka Isolir' : 'Isolir Secret',
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'delete',
                        child: Text('Hapus Secret'),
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
