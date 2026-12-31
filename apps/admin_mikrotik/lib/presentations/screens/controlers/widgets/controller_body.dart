import 'package:flutter/material.dart';

class ControllerState {
  final bool pppoeServerEnabled;
  final bool hotspotEnabled;
  final bool dhcpServerEnabled;
  final bool natMasqueradeEnabled;
  final double bandwidthCapMbps;

  const ControllerState({
    required this.pppoeServerEnabled,
    required this.hotspotEnabled,
    required this.dhcpServerEnabled,
    required this.natMasqueradeEnabled,
    required this.bandwidthCapMbps,
  });
}

class ControllerBody extends StatelessWidget {
  final ControllerState state;
  final ValueChanged<bool>? onTogglePppoe;
  final ValueChanged<bool>? onToggleHotspot;
  final ValueChanged<bool>? onToggleDhcp;
  final ValueChanged<bool>? onToggleNat;
  final ValueChanged<double>? onBandwidthCapChanged;
  final VoidCallback? onApplyBandwidth;
  final VoidCallback? onCreateBackup;
  final VoidCallback? onRebootRouter;
  final String lastCommandOutput;

  const ControllerBody({
    super.key,
    required this.state,
    this.onTogglePppoe,
    this.onToggleHotspot,
    this.onToggleDhcp,
    this.onToggleNat,
    this.onBandwidthCapChanged,
    this.onApplyBandwidth,
    this.onCreateBackup,
    this.onRebootRouter,
    this.lastCommandOutput = 'Ready. No pending RouterOS command.',
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return ListView(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        110 + MediaQuery.viewPaddingOf(context).bottom,
      ),
      children: [
        const Text(
          'Kontrol Layanan Router',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 10),
        Card(
          elevation: 0.5,
          child: Column(
            children: [
              SwitchListTile(
                title: const Text('PPPoE Server'),
                subtitle: const Text('Autentikasi klien fiber/LAN'),
                value: state.pppoeServerEnabled,
                onChanged: onTogglePppoe,
              ),
              const Divider(height: 1),
              SwitchListTile(
                title: const Text('Hotspot Gateway'),
                subtitle: const Text('Captive portal & voucher access'),
                value: state.hotspotEnabled,
                onChanged: onToggleHotspot,
              ),
              const Divider(height: 1),
              SwitchListTile(
                title: const Text('DHCP Server'),
                subtitle: const Text('Lease IP otomatis bridge lokal'),
                value: state.dhcpServerEnabled,
                onChanged: onToggleDhcp,
              ),
              const Divider(height: 1),
              SwitchListTile(
                title: const Text('Firewall NAT Masquerade'),
                subtitle: const Text('Outbound internet routing'),
                value: state.natMasqueradeEnabled,
                onChanged: onToggleNat,
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        const Text(
          'Limit Bandwidth Global',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 10),
        Card(
          elevation: 0.5,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Target Cap: ${state.bandwidthCapMbps.toStringAsFixed(0)} Mbps',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                Slider(
                  min: 10,
                  max: 500,
                  divisions: 49,
                  value: state.bandwidthCapMbps.clamp(10, 500),
                  onChanged: onBandwidthCapChanged,
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton.icon(
                    onPressed: onApplyBandwidth,
                    icon: const Icon(Icons.speed),
                    label: const Text('Terapkan Queue'),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        const Text(
          'Eksekusi Sistem',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            OutlinedButton.icon(
              onPressed: onCreateBackup,
              icon: const Icon(Icons.backup_outlined),
              label: const Text('Backup RSC'),
            ),
            FilledButton.tonalIcon(
              onPressed: onRebootRouter,
              icon: const Icon(Icons.restart_alt),
              label: const Text('Reboot Router'),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            lastCommandOutput,
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
          ),
        ),
      ],
    );
  }
}
