// D:/matrixsphere/apps/client_connectivity/lib/features/home/widgets/home_end_drawer.dart
import 'package:flutter/material.dart';

class HomeEndDrawer extends StatelessWidget {
  const HomeEndDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Detail MikroTik & Admin',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            const _InfoTile(label: 'SSID', value: 'MT-RumahOnline-5G'),
            const _InfoTile(label: 'Gateway', value: '192.168.88.1'),
            const _InfoTile(label: 'DNS', value: '1.1.1.1 / 8.8.8.8'),
            const _InfoTile(label: 'Queue Type', value: 'pcq-download-25m'),
            const _InfoTile(label: 'Sisa Masa Aktif', value: '19 jam 21 menit'),
            const Divider(height: 28),
            Text(
              'Promo Khusus Admin',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            const Card(
              elevation: 0,
              child: ListTile(
                leading: Icon(Icons.campaign_outlined),
                title: Text('Bonus 5 GB Malam Hari'),
                subtitle: Text(
                  'Berlaku 22:00–05:00 WIB untuk pelanggan terdaftar Shop Sphere.',
                ),
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Kontak Admin MikroTik: +62 812-0000-8888'),
                  ),
                );
              },
              icon: const Icon(Icons.support_agent),
              label: const Text('Hubungi Admin MikroTik'),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  final String label;
  final String value;

  const _InfoTile({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
          ),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
