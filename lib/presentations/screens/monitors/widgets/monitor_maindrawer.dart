import 'package:flutter/material.dart';

class MonitorMainDrawer extends StatelessWidget {
  final String monitorTitle;
  final String monitorStatus;
  final String bannerUrl;
  final String monitorPhotoUrl;

  const MonitorMainDrawer({
    super.key,
    this.monitorTitle = 'Live Monitor Center',
    this.monitorStatus = 'Semua Node Aktif • Real-time',
    this.bannerUrl =
        'https://images.unsplash.com/photo-1551288049-bebda4e38f71?w=1200',
    this.monitorPhotoUrl =
        'https://images.unsplash.com/photo-1527443224154-c4a3942d3acf?w=400',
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
                // Banner Monitor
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
                // Foto & Info Monitor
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
                            monitorPhotoUrl,
                            width: 60,
                            height: 60,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => const Icon(
                              Icons.desktop_windows_outlined,
                              size: 32,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        monitorTitle,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        monitorStatus,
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
            leading: const Icon(Icons.speed_outlined),
            title: const Text('Metrik Real-time'),
            onTap: () => Navigator.pop(context),
          ),
          ListTile(
            leading: const Icon(Icons.dns_outlined),
            title: const Text('Daftar Server & Node'),
            onTap: () => Navigator.pop(context),
          ),
          ListTile(
            leading: const Icon(Icons.notifications_active_outlined),
            title: const Text('Peringatan & Alert'),
            onTap: () => Navigator.pop(context),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.network_check_outlined),
            title: const Text('Uji Latensi'),
            onTap: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }
}
