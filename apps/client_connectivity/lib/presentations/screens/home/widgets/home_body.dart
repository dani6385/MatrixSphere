import 'package:client_connectivity/presentations/screens/home/data/home_data.dart';
import 'package:flutter/material.dart';


class HomeBody extends StatelessWidget {
  const HomeBody({
    super.key,
    required this.info,
    this.onToggleConnection,
    this.onVoucherLoginTap,
    this.onRefresh,
    this.onQuickActionTap,
  });

  final MikrotikNetworkInfo info;
  final VoidCallback? onToggleConnection;
  final VoidCallback? onVoucherLoginTap;
  final Future<void> Function()? onRefresh;
  final ValueChanged<String>? onQuickActionTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final statusColor = switch (info.state) {
      MikrotikConnectionState.connected => Colors.green,
      MikrotikConnectionState.connecting => Colors.orange,
      MikrotikConnectionState.error => theme.colorScheme.error,
      MikrotikConnectionState.disconnected => theme.colorScheme.outline,
    };

    final statusLabel = switch (info.state) {
      MikrotikConnectionState.connected => 'Terhubung ke MikroTik',
      MikrotikConnectionState.connecting => 'Menghubungkan...',
      MikrotikConnectionState.error => 'Koneksi Gagal',
      MikrotikConnectionState.disconnected => 'Belum Terhubung',
    };

    final content = ListView(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        110 + MediaQuery.viewPaddingOf(context).bottom,
      ),
      children: [
        // Kartu Utama Status Koneksi Wi-Fi -> MikroTik
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: LinearGradient(
              colors: [
                theme.colorScheme.primaryContainer,
                theme.colorScheme.surfaceContainerHighest,
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            border: Border.all(color: theme.colorScheme.outlineVariant),
          ),
          child: Column(
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: statusColor.withValues(alpha: 0.14),
                  border: Border.all(color: statusColor, width: 2),
                ),
                child: Icon(
                  info.isConnected ? Icons.wifi_rounded : Icons.wifi_off_rounded,
                  size: 36,
                  color: statusColor,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                info.ssid,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Text(
                statusLabel,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: statusColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: info.isConnecting ? null : onToggleConnection,
                      icon: Icon(
                        info.isConnected
                            ? Icons.power_settings_new_rounded
                            : Icons.link_rounded,
                      ),
                      label: Text(
                        info.isConnected ? 'Putuskan' : 'Hubungkan',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  OutlinedButton.icon(
                    onPressed: onVoucherLoginTap,
                    icon: const Icon(Icons.confirmation_number_outlined),
                    label: const Text('Voucher'),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Metrik Kecepatan & Sinyal
        Row(
          children: [
            Expanded(
              child: _MetricTile(
                icon: Icons.download_rounded,
                label: 'Download',
                value: '${info.downloadMbps.toStringAsFixed(1)} Mbps',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _MetricTile(
                icon: Icons.upload_rounded,
                label: 'Upload',
                value: '${info.uploadMbps.toStringAsFixed(1)} Mbps',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _MetricTile(
                icon: Icons.network_wifi_rounded,
                label: 'Sinyal',
                value: '${info.signalDbm} dBm',
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Pemakaian Kuota
        if (info.quotaLimitMb > 0)
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(color: theme.colorScheme.outlineVariant),
            ),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Pemakaian Kuota',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '${info.quotaUsedMb} MB / ${info.quotaLimitMb} MB',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  LinearProgressIndicator(
                    value: info.quotaProgress,
                    minHeight: 8,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 16),

        // Detail Jaringan MikroTik
        Text(
          'Detail Koneksi MikroTik',
          style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: theme.colorScheme.outlineVariant),
          ),
          child: Column(
            children: [
              _DetailRow(label: 'Router', value: info.routerName),
              const Divider(height: 1),
              _DetailRow(label: 'Gateway / IP Router', value: info.routerIp),
              const Divider(height: 1),
              _DetailRow(label: 'IP Perangkat', value: info.ipAddress),
              const Divider(height: 1),
              _DetailRow(label: 'MAC Address', value: info.macAddress),
              const Divider(height: 1),
              _DetailRow(label: 'Uptime Sesi', value: info.uptime),
              if (info.voucherCode != null && info.voucherCode!.isNotEmpty) ...[
                const Divider(height: 1),
                _DetailRow(label: 'Kode Voucher', value: info.voucherCode!),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Aksi Cepat
        Text(
          'Aksi Cepat',
          style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ActionChip(
              avatar: const Icon(Icons.qr_code_scanner_rounded, size: 18),
              label: const Text('Scan QR Wi-Fi'),
              onPressed: () => onQuickActionTap?.call('scan_qr'),
            ),
            ActionChip(
              avatar: const Icon(Icons.speed_rounded, size: 18),
              label: const Text('Speed Test'),
              onPressed: () => onQuickActionTap?.call('speed_test'),
            ),
            ActionChip(
              avatar: const Icon(Icons.router_outlined, size: 18),
              label: const Text('Ganti Router'),
              onPressed: () => onQuickActionTap?.call('switch_router'),
            ),
          ],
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

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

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
          Icon(icon, size: 18, color: theme.colorScheme.primary),
          const SizedBox(height: 6),
          Text(
            value,
            style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
            overflow: TextOverflow.ellipsis,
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

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.end,
            ),
          ),
        ],
      ),
    );
  }
}
