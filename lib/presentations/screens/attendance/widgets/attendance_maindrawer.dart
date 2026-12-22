import 'package:flutter/material.dart';

class AttendanceMainDrawer extends StatelessWidget {
  final String attendanceTitle;
  final String shiftInfo;
  final String bannerUrl;
  final String attendancePhotoUrl;

  const AttendanceMainDrawer({
    super.key,
    this.attendanceTitle = 'Attendance Portal',
    this.shiftInfo = 'Shift Pagi • 08:00 - 17:00 WIB',
    this.bannerUrl =
        'https://images.unsplash.com/photo-1517245386807-bb43f82c33c4?w=1200',
    this.attendancePhotoUrl =
        'https://images.unsplash.com/photo-1522071820081-009f0129c71c?w=400',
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
                // Banner Attendance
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
                // Foto & Info Attendance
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
                            attendancePhotoUrl,
                            width: 60,
                            height: 60,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => const Icon(
                              Icons.badge_outlined,
                              size: 32,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        attendanceTitle,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        shiftInfo,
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
            leading: const Icon(Icons.login_outlined),
            title: const Text('Check-in / Check-out'),
            onTap: () => Navigator.pop(context),
          ),
          ListTile(
            leading: const Icon(Icons.history_outlined),
            title: const Text('Riwayat Kehadiran'),
            onTap: () => Navigator.pop(context),
          ),
          ListTile(
            leading: const Icon(Icons.event_busy_outlined),
            title: const Text('Izin & Cuti'),
            onTap: () => Navigator.pop(context),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.location_on_outlined),
            title: const Text('Lokasi Kantor'),
            onTap: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }
}
