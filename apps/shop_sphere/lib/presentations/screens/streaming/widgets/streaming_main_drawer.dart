import 'package:flutter/material.dart';
import 'streaming_data.dart';

class StreamingMainDrawer extends StatelessWidget {
  final CompanyDrawerProfile company;
  final List<StreamChannelItem> channels;
  final String? activeChannelId;
  final ValueChanged<StreamChannelItem>? onSelectChannel;
  final VoidCallback? onNavigateHome;
  final VoidCallback? onNavigateManagement;
  final VoidCallback? onNavigateAttendanceHistory;
  final VoidCallback? onNavigateAttendanceCalendar;
  final VoidCallback? onNavigateNotifications;
  final VoidCallback? onNavigateSettings;

  const StreamingMainDrawer({
    super.key,
    required this.company,
    this.channels = const [],
    this.activeChannelId,
    this.onSelectChannel,
    this.onNavigateHome,
    this.onNavigateManagement,
    this.onNavigateAttendanceHistory,
    this.onNavigateAttendanceCalendar,
    this.onNavigateNotifications,
    this.onNavigateSettings,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Drawer(
      child: Column(
        children: [
          // Banner + Foto/Logo Perusahaan
          SizedBox(
            height: 196,
            width: double.infinity,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.network(
                  company.bannerUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [scheme.primary, scheme.primaryContainer],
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
                        Colors.black.withValues(alpha: 0.78),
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
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 54,
                              height: 54,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.85),
                                  width: 2,
                                ),
                                color: scheme.surface,
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: Image.network(
                                company.logoUrl,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => Icon(
                                  Icons.apartment,
                                  color: scheme.primary,
                                  size: 28,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    company.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 17,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    company.tagline,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: Colors.white.withValues(alpha: 0.85),
                                      fontSize: 12,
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
                if (onNavigateHome != null)
                  ListTile(
                    leading: const Icon(Icons.home_outlined),
                    title: const Text('Beranda'),
                    onTap: () {
                      Navigator.pop(context);
                      onNavigateHome!();
                    },
                  ),
                if (onNavigateManagement != null)
                  ListTile(
                    leading: const Icon(Icons.groups_outlined),
                    title: const Text('Manajemen Pekerja'),
                    onTap: () {
                      Navigator.pop(context);
                      onNavigateManagement!();
                    },
                  ),
                if (onNavigateAttendanceHistory != null)
                  ListTile(
                    leading: const Icon(Icons.history),
                    title: const Text('Riwayat Absensi'),
                    onTap: () {
                      Navigator.pop(context);
                      onNavigateAttendanceHistory!();
                    },
                  ),
                if (onNavigateAttendanceCalendar != null)
                  ListTile(
                    leading: const Icon(Icons.calendar_month_outlined),
                    title: const Text('Kalender Absensi'),
                    onTap: () {
                      Navigator.pop(context);
                      onNavigateAttendanceCalendar!();
                    },
                  ),
                if (onNavigateNotifications != null)
                  ListTile(
                    leading: const Icon(Icons.notifications_outlined),
                    title: const Text('Notifikasi'),
                    onTap: () {
                      Navigator.pop(context);
                      onNavigateNotifications!();
                    },
                  ),
                if (channels.isNotEmpty) ...[
                  const Divider(height: 20),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
                    child: Text(
                      'CHANNEL STREAM',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                          ),
                    ),
                  ),
                  for (final ch in channels)
                    ListTile(
                      dense: true,
                      selected: ch.id == activeChannelId,
                      leading: Icon(
                        Icons.videocam,
                        color: ch.isOnline ? Colors.green : scheme.outline,
                      ),
                      title: Text(
                        ch.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(ch.sourceLabel),
                      onTap: () {
                        Navigator.pop(context);
                        onSelectChannel?.call(ch);
                      },
                    ),
                ],
              ],
            ),
          ),

          if (onNavigateSettings != null) ...[
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.settings_outlined),
              title: const Text('Pengaturan'),
              onTap: () {
                Navigator.pop(context);
                onNavigateSettings!();
              },
            ),
          ],
        ],
      ),
    );
  }
}
