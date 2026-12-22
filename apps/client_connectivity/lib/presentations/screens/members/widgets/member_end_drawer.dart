import 'package:flutter/material.dart';

class MemberEndDrawer extends StatelessWidget {
  final String memberName;
  final String memberService;
  final String ipAddress;
  final String macAddress;
  final String profileBandwidth;
  final bool isOnline;
  final String? bannerUrl;
  final String? photoUrl;
  final VoidCallback? onDisconnect;
  final VoidCallback? onToggleIsolate;

  const MemberEndDrawer({
    super.key,
    this.memberName = 'Pilih Member',
    this.memberService = 'PPPoE Secret',
    this.ipAddress = '10.10.10.2',
    this.macAddress = '00:00:00:00:00:00',
    this.profileBandwidth = '20M / 20M',
    this.isOnline = false,
    this.bannerUrl,
    this.photoUrl,
    this.onDisconnect,
    this.onToggleIsolate,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Drawer(
      child: Column(
        children: [
          // Header: Banner + Foto Member
          SizedBox(
            height: 205,
            width: double.infinity,
            child: Stack(
              fit: StackFit.expand,
              children: [
                bannerUrl != null && bannerUrl!.isNotEmpty
                    ? Image.network(
                        bannerUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => _fallbackBanner(colorScheme),
                      )
                    : _fallbackBanner(colorScheme),
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.25),
                        Colors.black.withValues(alpha: 0.85),
                      ],
                    ),
                  ),
                ),
                SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 60,
                              height: 60,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: Colors.white, width: 2),
                                color: colorScheme.surfaceContainerHighest,
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: photoUrl != null && photoUrl!.isNotEmpty
                                  ? Image.network(
                                      photoUrl!,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, _, _) =>
                                          const Icon(Icons.person_pin, size: 30),
                                    )
                                  : const Icon(Icons.person_pin, size: 30),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    memberName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    memberService,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: Colors.white.withValues(alpha: 0.86),
                                      fontSize: 12,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: (isOnline ? Colors.green : Colors.orange)
                                          .withValues(alpha: 0.35),
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(
                                        color: isOnline
                                            ? Colors.greenAccent
                                            : Colors.orangeAccent,
                                        width: 0.8,
                                      ),
                                    ),
                                    child: Text(
                                      isOnline ? 'Online' : 'Offline',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 10,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              children: [
                ListTile(
                  leading: const Icon(Icons.lan_outlined),
                  title: const Text('IP Address'),
                  subtitle: Text(ipAddress),
                ),
                ListTile(
                  leading: const Icon(Icons.memory_outlined),
                  title: const Text('MAC Address'),
                  subtitle: Text(macAddress),
                ),
                ListTile(
                  leading: const Icon(Icons.speed_outlined),
                  title: const Text('Rate Limit'),
                  subtitle: Text(profileBandwidth),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.block_outlined),
                  title: const Text('Isolir / Buka Isolir'),
                  onTap: onToggleIsolate,
                ),
              ],
            ),
          ),

          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.tonalIcon(
                  onPressed: onDisconnect,
                  icon: const Icon(Icons.link_off),
                  label: const Text('Putuskan Sesi'),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _fallbackBanner(ColorScheme scheme) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [scheme.secondary, scheme.tertiary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
    );
  }
}
