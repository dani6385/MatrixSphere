import 'package:flutter/material.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';

class HomeEndDrawer extends StatelessWidget {
  final String userName;
  final String userEmail;
  final String bannerUrl;
  final String avatarUrl;
  final VoidCallback? onUserProfileTap;

  const HomeEndDrawer({
    super.key,
    this.userName = 'Rina Kusuma',
    this.userEmail = 'rina.kusuma@perusahaan.co.id',
    this.bannerUrl =
        'https://images.unsplash.com/photo-1507525428034-b723cf961d3e?w=1200',
    this.avatarUrl =
        'https://images.unsplash.com/photo-1494790108377-be9c29b29330?w=400',
    this.onUserProfileTap,
  });
  void _openUserProfile(BuildContext context) {
    Navigator.pop(context); // Tutup drawer dulu
    if (onUserProfileTap != null) {
      onUserProfileTap!();
      return;
    }
    AppNavigation.pushToUserProfile(context);
  }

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
                // Banner User (bisa diklik)
                Positioned.fill(
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => _openUserProfile(context),
                      child: Image.network(
                        bannerUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Container(
                          color: Theme.of(context).colorScheme.secondary,
                        ),
                      ),
                    ),
                  ),
                ),
                // Overlay gelap agar teks kontras (abaikan klik agar tembus ke banner)
                IgnorePointer(
                  child: Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.black26, Colors.black87],
                      ),
                    ),
                  ),
                ),
                // Foto & Identitas User
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 40, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      // Foto Profil User (bisa diklik terpisah dengan efek ripple)
                      Material(
                        color: Colors.white,
                        shape: const CircleBorder(),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () => _openUserProfile(context),
                          child: SizedBox(
                            width: 64,
                            height: 64,
                            child: Padding(
                              padding: const EdgeInsets.all(2),
                              child: CircleAvatar(
                                radius: 30,
                                backgroundImage: NetworkImage(avatarUrl),
                                onBackgroundImageError: (_, _) {},
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      IgnorePointer(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              userName,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              userEmail,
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
              ],
            ),
          ),
          ListTile(
            leading: const Icon(Icons.person_outline),
            title: const Text('Akun Saya'),
            onTap: () => _openUserProfile(context),
          ),
          ListTile(
            leading: const Icon(Icons.settings_outlined),
            title: const Text('Pengaturan'),
            onTap: () => Navigator.pop(context),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.red),
            title: const Text('Keluar', style: TextStyle(color: Colors.red)),
            onTap: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }
}
