import 'package:flutter/material.dart';
import 'streaming_data.dart';

class StreamingEndDrawer extends StatelessWidget {
  final UserDrawerProfile user;
  final VoidCallback? onOpenProfile;
  final VoidCallback? onOpenCompanyProfile;
  final VoidCallback? onOpenSettings;
  final VoidCallback? onLogout;

  const StreamingEndDrawer({
    super.key,
    required this.user,
    this.onOpenProfile,
    this.onOpenCompanyProfile,
    this.onOpenSettings,
    this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Drawer(
      child: Column(
        children: [
          // Banner + Foto Profil
          SizedBox(
            height: 212,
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
                        Colors.black.withValues(alpha: 0.82),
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
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Stack(
                              children: [
                                CircleAvatar(
                                  radius: 32,
                                  backgroundColor: scheme.surface,
                                  child: CircleAvatar(
                                    radius: 30,
                                    backgroundImage: NetworkImage(user.avatarUrl),
                                    onBackgroundImageError: (_, _) {},
                                    child: user.avatarUrl.isEmpty
                                        ? const Icon(Icons.person, size: 30)
                                        : null,
                                  ),
                                ),
                                Positioned(
                                  right: 1,
                                  bottom: 1,
                                  child: Container(
                                    width: 14,
                                    height: 14,
                                    decoration: BoxDecoration(
                                      color: user.isOnline
                                          ? Colors.green
                                          : Colors.grey,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: Colors.white,
                                        width: 2,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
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
                                    user.roleLabel,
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
                                      color: Colors.white.withValues(alpha: 0.72),
                                      fontSize: 11.5,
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
                if (onOpenProfile != null)
                  ListTile(
                    leading: const Icon(Icons.badge_outlined),
                    title: const Text('Profil Saya'),
                    onTap: () {
                      Navigator.pop(context);
                      onOpenProfile!();
                    },
                  ),
                if (onOpenCompanyProfile != null)
                  ListTile(
                    leading: const Icon(Icons.apartment_outlined),
                    title: const Text('Profil Perusahaan'),
                    onTap: () {
                      Navigator.pop(context);
                      onOpenCompanyProfile!();
                    },
                  ),
                if (onOpenSettings != null)
                  ListTile(
                    leading: const Icon(Icons.settings_outlined),
                    title: const Text('Pengaturan Stream'),
                    onTap: () {
                      Navigator.pop(context);
                      onOpenSettings!();
                    },
                  ),
              ],
            ),
          ),

          if (onLogout != null) ...[
            const Divider(height: 1),
            ListTile(
              leading: Icon(Icons.logout, color: scheme.error),
              title: Text(
                'Keluar dari Sesi',
                style: TextStyle(color: scheme.error),
              ),
              onTap: () {
                Navigator.pop(context);
                onLogout!();
              },
            ),
          ],
        ],
      ),
    );
  }
}
