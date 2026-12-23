import 'package:flutter/material.dart';
import 'package:matrix_sphere/presentations/screens/monitors/data/monitor_data.dart';

class MonitorEndDrawer extends StatelessWidget {
  final MonitorUserDrawerData user;
  final int crashCount;
  final int logCount;
  final int analyticsCount;
  final VoidCallback? onResetSeedData;
  final VoidCallback? onOpenProfile;
  final VoidCallback? onOpenSettings;

  const MonitorEndDrawer({
    super.key,
    required this.user,
    this.crashCount = 0,
    this.logCount = 0,
    this.analyticsCount = 0,
    this.onResetSeedData,
    this.onOpenProfile,
    this.onOpenSettings,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Drawer(
      child: Column(
        children: [
          // Banner + Foto Profil
          SizedBox(
            height: 214,
            width: double.infinity,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.network(
                  user.bannerUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [scheme.secondary, scheme.primary],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                  ),
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.black.withValues(alpha: 0.25),
                        Colors.black.withValues(alpha: 0.84),
                      ],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                  ),
                ),
                SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        CircleAvatar(
                          radius: 32,
                          backgroundColor: scheme.surface,
                          child: CircleAvatar(
                            radius: 30,
                            backgroundImage: NetworkImage(user.photoUrl),
                            onBackgroundImageError: (_, _) {},
                            child: user.photoUrl.isEmpty
                                ? const Icon(Icons.person, size: 30)
                                : null,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                user.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 16.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                user.divisionLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.9),
                                  fontSize: 12.5,
                                ),
                              ),
                              Text(
                                user.email,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.75),
                                  fontSize: 11.5,
                                ),
                              ),
                            ],
                          ),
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
                  leading: const Icon(Icons.bug_report_outlined),
                  title: const Text('Crashes (Mock)'),
                  trailing: Text('$crashCount'),
                ),
                ListTile(
                  leading: const Icon(Icons.receipt_long_outlined),
                  title: const Text('Logs (Mock)'),
                  trailing: Text('$logCount'),
                ),
                ListTile(
                  leading: const Icon(Icons.analytics_outlined),
                  title: const Text('Analytics (Mock)'),
                  trailing: Text('$analyticsCount'),
                ),
                const Divider(),
                ListTile(
                  leading: Icon(
                    user.canDeleteTelemetry
                        ? Icons.verified_user_outlined
                        : Icons.lock_outline,
                  ),
                  title: const Text('Izin Hapus Telemetri'),
                  subtitle: Text(
                    user.canDeleteTelemetry ? 'Aktif (IT)' : 'Read-only',
                  ),
                ),
                if (onResetSeedData != null)
                  ListTile(
                    leading: const Icon(Icons.restore),
                    title: const Text('Pulihkan Data Hardcoded'),
                    onTap: () {
                      Navigator.pop(context);
                      onResetSeedData!();
                    },
                  ),
                if (onOpenProfile != null)
                  ListTile(
                    leading: const Icon(Icons.badge_outlined),
                    title: const Text('Profil Saya'),
                    onTap: () {
                      Navigator.pop(context);
                      onOpenProfile!();
                    },
                  ),
                if (onOpenSettings != null)
                  ListTile(
                    leading: const Icon(Icons.settings_outlined),
                    title: const Text('Pengaturan'),
                    onTap: () {
                      Navigator.pop(context);
                      onOpenSettings!();
                    },
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
