// D:/matrixsphere/apps/admin_mikrotik/lib/screens/home/home_end_drawer.dart
import 'package:flutter/material.dart';

class HomeEndDrawer extends StatelessWidget {
  const HomeEndDrawer({
    super.key,
    required this.protocolFilter,
    required this.expiryWindowMinutes,
    required this.autoRefresh,
    required this.onProtocolFilterChanged,
    required this.onExpiryWindowChanged,
    required this.onAutoRefreshChanged,
    required this.onDisconnectAllExpired,
  });

  final String protocolFilter; // 'ALL', 'Hotspot', 'PPPoE'
  final int expiryWindowMinutes; // 15, 30, 60
  final bool autoRefresh;

  final void Function(String protocol) onProtocolFilterChanged;
  final void Function(int minutes) onExpiryWindowChanged;
  final void Function(bool value) onAutoRefreshChanged;
  final VoidCallback onDisconnectAllExpired;

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Filter & Kontrol Sesi',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 16),
            const Text('Protokol Pengguna'),
            const SizedBox(height: 8),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'ALL', label: Text('Semua')),
                ButtonSegment(value: 'Hotspot', label: Text('Hotspot')),
                ButtonSegment(value: 'PPPoE', label: Text('PPPoE')),
              ],
              selected: {protocolFilter},
              onSelectionChanged: (set) => onProtocolFilterChanged(set.first),
            ),
            const SizedBox(height: 20),
            const Text('Ambang Sesi Akan Berakhir'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [15, 30, 60].map((mins) {
                return ChoiceChip(
                  label: Text('<= $mins m'),
                  selected: expiryWindowMinutes == mins,
                  onSelected: (_) => onExpiryWindowChanged(mins),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Auto Refresh (15s)'),
              subtitle: const Text('Sinkronisasi sesi & CPU router'),
              value: autoRefresh,
              onChanged: onAutoRefreshChanged,
            ),
            const Divider(height: 32),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(foregroundColor: Colors.redAccent),
              onPressed: onDisconnectAllExpired,
              icon: const Icon(Icons.link_off_rounded),
              label: const Text('Putuskan Semua Sesi Expired'),
            ),
          ],
        ),
      ),
    );
  }
}
