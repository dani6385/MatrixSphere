import 'package:flutter/material.dart';
import 'package:matrix_sphere/presentations/screens/attendance/data/attendance_data.dart';

class AttendanceMainDrawer extends StatelessWidget {
  final String attendanceTitle;
  final String shiftInfo;
  final String bannerUrl;
  final String attendancePhotoUrl;
  final WorkerGroup selectedGroup;
  final ValueChanged<WorkerGroup>? onSelectGroup;
  final VoidCallback? onQuickCheckIn;
  final VoidCallback? onOpenHistory;
  final VoidCallback? onOpenLeave;
  final VoidCallback? onOpenLocation;

  const AttendanceMainDrawer({
    super.key,
    this.attendanceTitle = 'Attendance Portal',
    this.shiftInfo = 'Seller Sphere × Matrix Sphere • WIB',
    this.bannerUrl =
        'https://images.unsplash.com/photo-1517245386807-bb43f82c33c4?w=1200',
    this.attendancePhotoUrl =
        'https://images.unsplash.com/photo-1522071820081-009f0129c71c?w=400',
    this.selectedGroup = WorkerGroup.all,
    this.onSelectGroup,
    this.onQuickCheckIn,
    this.onOpenHistory,
    this.onOpenLeave,
    this.onOpenLocation,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          SizedBox(
            height: 210,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.network(
                  bannerUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(color: scheme.primary),
                ),
                Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Colors.black26, Colors.black87],
                    ),
                  ),
                ),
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
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Text(
              'KELOMPOK PEKERJA',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                  ),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.groups_outlined),
            title: const Text('Semua (Seller & Matrix)'),
            selected: selectedGroup == WorkerGroup.all,
            onTap: () {
              Navigator.pop(context);
              onSelectGroup?.call(WorkerGroup.all);
            },
          ),
          ListTile(
            leading: const Icon(Icons.storefront_outlined),
            title: const Text('Pekerja Seller'),
            selected: selectedGroup == WorkerGroup.seller,
            onTap: () {
              Navigator.pop(context);
              onSelectGroup?.call(WorkerGroup.seller);
            },
          ),
          ListTile(
            leading: const Icon(Icons.hub_outlined),
            title: const Text('Pekerja Matrix'),
            selected: selectedGroup == WorkerGroup.matrix,
            onTap: () {
              Navigator.pop(context);
              onSelectGroup?.call(WorkerGroup.matrix);
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.login_outlined),
            title: const Text('Check-in / Check-out'),
            onTap: () {
              Navigator.pop(context);
              onQuickCheckIn?.call();
            },
          ),
          ListTile(
            leading: const Icon(Icons.history_outlined),
            title: const Text('Riwayat Kehadiran'),
            onTap: () {
              Navigator.pop(context);
              onOpenHistory?.call();
            },
          ),
          ListTile(
            leading: const Icon(Icons.event_busy_outlined),
            title: const Text('Izin & Cuti'),
            onTap: () {
              Navigator.pop(context);
              onOpenLeave?.call();
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.location_on_outlined),
            title: const Text('Lokasi & Geofence'),
            onTap: () {
              Navigator.pop(context);
              onOpenLocation?.call();
            },
          ),
        ],
      ),
    );
  }
}
