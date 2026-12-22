import 'package:flutter/material.dart';

class SystemMainDrawer extends StatelessWidget {
  final String systemName;
  final String systemVersion;
  final String bannerUrl;
  final String systemPhotoUrl;

  const SystemMainDrawer({
    super.key,
    this.systemName = 'Core System Engine',
    this.systemVersion = 'Versi 2.4.0 • Stabil',
    this.bannerUrl =
        'https://images.unsplash.com/photo-1518770660439-4636190af475?w=1200',
    this.systemPhotoUrl =
        'https://images.unsplash.com/photo-1558494949-ef010cbdcc31?w=400',
  });

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          SizedBox(
            height: 210,
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Banner Sistem
                Image.network(
                  bannerUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
                // Overlay gelap agar teks terbaca
                Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black26,
                        Colors.black87,
                      ],
                    ),
                  ),
                ),
                // Foto & Info Sistem
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 40, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      CircleAvatar(
                        radius: 32,
                        backgroundColor: Colors.white,
                        child: ClipOval(
                          child: Image.network(
                            systemPhotoUrl,
                            width: 60,
                            height: 60,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => const Icon(
                              Icons.memory,
                              size: 32,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        systemName,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        systemVersion,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          ListTile(
            leading: const Icon(Icons.dashboard_customize_outlined),
            title: const Text('Ringkasan Sistem'),
            onTap: () => Navigator.pop(context),
          ),
          ListTile(
            leading: const Icon(Icons.storage_outlined),
            title: const Text('Penyimpanan & Cache'),
            onTap: () => Navigator.pop(context),
          ),
          ListTile(
            leading: const Icon(Icons.terminal_outlined),
            title: const Text('Log Aktivitas'),
            onTap: () => Navigator.pop(context),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.system_update_alt),
            title: const Text('Periksa Pembaruan'),
            onTap: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }
}
