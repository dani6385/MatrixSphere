// D:/matrixsphere/apps/admin_mikrotik/lib/screens/home/home_body.dart
import 'package:flutter/material.dart';
import 'package:admin_mikrotik/navigations/admin_role_guard.dart';

class MikrotikSessionItem {
  const MikrotikSessionItem({
    required this.username,
    required this.ipAddress,
    required this.macAddress,
    required this.profile,
    required this.remaining,
    this.protocol = 'Hotspot',
  });

  final String username;
  final String ipAddress;
  final String macAddress;
  final String profile;
  final Duration remaining;
  final String protocol;
}

class HomeBody extends StatelessWidget {
  const HomeBody({
    super.key,
    required this.guardResult,
    required this.activeUsersCount,
    required this.hotspotCount,
    required this.pppoeCount,
    required this.cpuLoadPercent,
    required this.uptimeLabel,
    required this.expiringSessions,
    required this.onUploadVoucherSales,
    required this.onRebootRouter,
    required this.onFlushDns,
    required this.onSyncSessions,
    required this.onExtendSession,
    required this.onDisconnectSession,
  });

  final AdminGuardDecisionResult guardResult;
  final int activeUsersCount;
  final int hotspotCount;
  final int pppoeCount;
  final double cpuLoadPercent;
  final String uptimeLabel;
  final List<MikrotikSessionItem> expiringSessions;

  final VoidCallback onUploadVoucherSales;
  final VoidCallback onRebootRouter;
  final VoidCallback onFlushDns;
  final VoidCallback onSyncSessions;
  final void Function(MikrotikSessionItem item) onExtendSession;
  final void Function(MikrotikSessionItem item) onDisconnectSession;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () async => onSyncSessions(),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _SectionTitle(
            title: 'Ringkasan Pengguna & Router',
            subtitle: 'Uptime: $uptimeLabel • CPU: ${cpuLoadPercent.toStringAsFixed(1)}%',
          ),
          const SizedBox(height: 10),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.55,
            children: [
              _KpiCard(
                label: 'Total Pengguna Aktif',
                value: '$activeUsersCount',
                icon: Icons.groups_rounded,
                accent: Colors.blue,
              ),
              _KpiCard(
                label: 'Hotspot / PPPoE',
                value: '$hotspotCount / $pppoeCount',
                icon: Icons.wifi_tethering_rounded,
                accent: Colors.teal,
              ),
              _KpiCard(
                label: 'Sesi Akan Berakhir',
                value: '${expiringSessions.length}',
                icon: Icons.timer_off_rounded,
                accent: expiringSessions.isEmpty ? Colors.green : Colors.amber,
              ),
              _KpiCard(
                label: 'Akun Penjualan',
                value: guardResult.salesAccountId ?? '-',
                icon: Icons.receipt_long_rounded,
                accent: guardResult.canUploadVoucherSales
                    ? Colors.indigo
                    : Colors.redAccent,
              ),
            ],
          ),
          const SizedBox(height: 20),
          const _SectionTitle(
            title: 'Kontrol Mikrotik',
            subtitle: 'Eksekusi cepat status router & upload penjualan voucher',
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              FilledButton.icon(
                onPressed:
                    guardResult.canUploadVoucherSales ? onUploadVoucherSales : null,
                icon: const Icon(Icons.cloud_upload_rounded),
                label: const Text('Upload Penjualan Voucher'),
              ),
              OutlinedButton.icon(
                onPressed: onSyncSessions,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Sync Sesi'),
              ),
              OutlinedButton.icon(
                onPressed: onFlushDns,
                icon: const Icon(Icons.cleaning_services_rounded),
                label: const Text('Flush DNS'),
              ),
              OutlinedButton.icon(
                onPressed: onRebootRouter,
                icon: const Icon(Icons.restart_alt_rounded),
                label: const Text('Reboot Router'),
              ),
            ],
          ),
          const SizedBox(height: 22),
          _SectionTitle(
            title: 'Sesi yang Akan Berakhir',
            subtitle: 'Prioritas perpanjangan atau pemutusan koneksi',
          ),
          const SizedBox(height: 10),
          if (expiringSessions.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('Tidak ada sesi yang akan berakhir dalam waktu dekat.'),
              ),
            )
          else
            ...expiringSessions.map(
              (item) => Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Colors.amber.withValues(alpha: 0.18),
                    child: const Icon(Icons.hourglass_bottom_rounded, color: Colors.amber),
                  ),
                  title: Text(
                    '${item.username} (${item.protocol})',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    'IP: ${item.ipAddress} • MAC: ${item.macAddress}\n'
                    'Profil: ${item.profile} • Sisa: ${_formatDuration(item.remaining)}',
                  ),
                  isThreeLine: true,
                  trailing: PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'extend') onExtendSession(item);
                      if (value == 'disconnect') onDisconnectSession(item);
                    },
                    itemBuilder: (context) => const [
                      PopupMenuItem(value: 'extend', child: Text('Perpanjang Sesi')),
                      PopupMenuItem(value: 'disconnect', child: Text('Putuskan Sesi')),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  String _formatDuration(Duration d) {
    if (d.inHours > 0) {
      return '${d.inHours}j ${d.inMinutes.remainder(60)}m';
    }
    return '${d.inMinutes}m ${d.inSeconds.remainder(60)}d';
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
        ),
        Text(
          subtitle,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Colors.grey,
              ),
        ),
      ],
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.accent,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(icon, size: 18, color: accent),
                const Spacer(),
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
                ),
              ],
            ),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
