import 'package:flutter/material.dart';
import 'package:matrix_sphere/models/system_overview_model.dart';

class SystemMetricsSection extends StatelessWidget {
  final SystemDashboardData data;
  final VoidCallback? onOpenAnalyticsDetail;
  final VoidCallback? onOpenCrashlyticsDetail;

  const SystemMetricsSection({
    super.key,
    required this.data,
    this.onOpenAnalyticsDetail,
    this.onOpenCrashlyticsDetail,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Analytics Sistem',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _MetricCard(
                title: 'Pengguna Aktif',
                value: '${data.activeUsersToday}',
                subtitle: 'Hari ini',
                icon: Icons.people_outline,
                color: Colors.blue,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _MetricCard(
                title: 'Seller Aktif',
                value: '${data.activeSellers}',
                subtitle: 'Terverifikasi',
                icon: Icons.storefront_outlined,
                color: Colors.teal,
              ),
            ),
          ],
        ),
        if (onOpenAnalyticsDetail != null) ...[
          const SizedBox(height: 4),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: onOpenAnalyticsDetail,
              icon: const Icon(Icons.open_in_new, size: 18),
              label: const Text('Buka Laporan Analytics Lengkap'),
            ),
          ),
        ],
        const Divider(height: 28),
        Text(
          'Firebase Crashlytics',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _MetricCard(
                title: 'Crash-Free Users',
                value: '${data.crashFreeRate}%',
                subtitle: '7 hari terakhir',
                icon: Icons.verified_outlined,
                color: Colors.green,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _MetricCard(
                title: 'Crash Belum Selesai',
                value: '${data.unresolvedCrashCount}',
                subtitle: 'Perlu investigasi',
                icon: Icons.bug_report_outlined,
                color: data.unresolvedCrashCount > 0 ? Colors.red : Colors.grey,
              ),
            ),
          ],
        ),
        if (onOpenCrashlyticsDetail != null) ...[
          const SizedBox(height: 4),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: onOpenCrashlyticsDetail,
              icon: const Icon(Icons.open_in_new, size: 18),
              label: const Text('Lihat Stack Trace Crashlytics'),
            ),
          ),
        ],
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color color;

  const _MetricCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color),
            const SizedBox(height: 10),
            Text(
              value,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 2),
            Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 12,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}