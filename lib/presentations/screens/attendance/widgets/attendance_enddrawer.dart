import 'package:flutter/material.dart';

class AttendanceEndDrawer extends StatelessWidget {
  final String menuTitle;
  final String menuSubtitle;
  final String bannerUrl;
  final String menuPhotoUrl;

  const AttendanceEndDrawer({
    super.key,
    this.menuTitle = 'Menu Attendance',
    this.menuSubtitle = 'Filter status & rekap cepat',
    this.bannerUrl =
        'https://images.unsplash.com/photo-1497366216548-37526070297c?w=1200',
    this.menuPhotoUrl =
        'https://images.unsplash.com/photo-1454165804606-c3d57bc86b40?w=400',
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
                // Banner Menu
                Image.network(
                  bannerUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(
                    color: Theme.of(context).colorScheme.secondary,
                  ),
                ),
                // Overlay gelap agar teks kontras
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
                // Foto & Identitas Menu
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
                            menuPhotoUrl,
                            width: 60,
                            height: 60,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => const Icon(
                              Icons.menu_open,
                              size: 32,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        menuTitle,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        menuSubtitle,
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
            leading: const Icon(Icons.check_circle_outline),
            title: const Text('Hadir Tepat Waktu'),
            onTap: () => Navigator.pop(context),
          ),
          ListTile(
            leading: const Icon(Icons.schedule_outlined),
            title: const Text('Terlambat'),
            onTap: () => Navigator.pop(context),
          ),
          ListTile(
            leading: const Icon(Icons.download_outlined),
            title: const Text('Unduh Rekap Absensi'),
            onTap: () => Navigator.pop(context),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.refresh, color: Colors.teal),
            title: const Text(
              'Sinkronkan Log',
              style: TextStyle(color: Colors.teal),
            ),
            onTap: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }
}
