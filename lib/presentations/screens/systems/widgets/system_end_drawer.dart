import 'package:flutter/material.dart';

class SystemEndDrawer extends StatelessWidget {
  final String menuTitle;
  final String menuSubtitle;
  final String bannerUrl;
  final String menuPhotoUrl;
  final int overdueComplaints;
  final int suspendedSellers;
  final VoidCallback? onSyncNow;
  final VoidCallback? onResetSeed;
  final VoidCallback? onExportSummary;

  const SystemEndDrawer({
    super.key,
    this.menuTitle = 'Kontrol Moderasi',
    this.menuSubtitle = 'SLA komplain, sanksi & eskalasi',
    this.bannerUrl =
        'https://images.unsplash.com/photo-1550751827-4bd374c3f58b?w=1200',
    this.menuPhotoUrl =
        'https://images.unsplash.com/photo-1526374965328-7f61d4dc18c5?w=400',
    this.overdueComplaints = 0,
    this.suspendedSellers = 0,
    this.onSyncNow,
    this.onResetSeed,
    this.onExportSummary,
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
                  errorBuilder: (_, _, _) => Container(color: scheme.secondary),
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
                            menuPhotoUrl,
                            width: 60,
                            height: 60,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) =>
                                const Icon(Icons.widgets, size: 32),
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
            leading: const Icon(Icons.mark_chat_unread_outlined),
            title: const Text('Komplain Melewati SLA'),
            trailing: Text('$overdueComplaints'),
          ),
          ListTile(
            leading: const Icon(Icons.block_outlined),
            title: const Text('Seller Dibekukan'),
            trailing: Text('$suspendedSellers'),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.sync_outlined),
            title: const Text('Sinkronkan Data'),
            onTap: () {
              Navigator.pop(context);
              onSyncNow?.call();
            },
          ),
          ListTile(
            leading: const Icon(Icons.content_copy_outlined),
            title: const Text('Salin Ringkasan Audit'),
            onTap: () {
              Navigator.pop(context);
              onExportSummary?.call();
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.restart_alt, color: Colors.orange),
            title: const Text(
              'Pulihkan Data Mock',
              style: TextStyle(color: Colors.orange),
            ),
            onTap: () {
              Navigator.pop(context);
              onResetSeed?.call();
            },
          ),
        ],
      ),
    );
  }
}
