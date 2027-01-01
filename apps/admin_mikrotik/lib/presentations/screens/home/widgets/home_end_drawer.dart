import 'package:flutter/material.dart';

class HomeEndDrawer extends StatelessWidget {
  final String userName;
  final String userRole;
  final String sessionId;
  final String? userBannerUrl;
  final String? userPhotoUrl;
  final VoidCallback? onLogout;

  const HomeEndDrawer({
    super.key,
    this.userName = 'Dani Nurjaman',
    this.userRole = 'Network & Systems Admin',
    this.sessionId = 'MatrixSessionAuth • Active',
    this.userBannerUrl,
    this.userPhotoUrl,
    this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Drawer(
      child: Column(
        children: [
          // Header: Banner User + Foto User
          SizedBox(
            height: 205,
            width: double.infinity,
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Banner User
                userBannerUrl != null && userBannerUrl!.isNotEmpty
                    ? Image.network(
                        userBannerUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => _defaultUserBanner(colorScheme),
                      )
                    : _defaultUserBanner(colorScheme),

                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.25),
                        Colors.black.withValues(alpha: 0.82),
                      ],
                    ),
                  ),
                ),

                SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Row(
                          children: [
                            // Foto User
                            CircleAvatar(
                              radius: 30,
                              backgroundColor: Colors.white,
                              child: CircleAvatar(
                                radius: 28,
                                backgroundColor:
                                    colorScheme.surfaceContainerHighest,
                                backgroundImage: (userPhotoUrl != null &&
                                        userPhotoUrl!.isNotEmpty)
                                    ? NetworkImage(userPhotoUrl!)
                                    : null,
                                child: (userPhotoUrl == null ||
                                        userPhotoUrl!.isEmpty)
                                    ? Icon(
                                        Icons.person_rounded,
                                        size: 30,
                                        color: colorScheme.primary,
                                      )
                                    : null,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    userName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    userRole,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: Colors.white.withValues(alpha: 0.85),
                                      fontSize: 12,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.green.withValues(alpha: 0.25),
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(
                                        color: Colors.greenAccent,
                                        width: 0.8,
                                      ),
                                    ),
                                    child: Text(
                                      sessionId,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 10,
                                      ),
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

          // Detail Sesi & Preferensi
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              children: [
                const ListTile(
                  leading: Icon(Icons.verified_user_outlined),
                  title: Text('Sesi Login'),
                  subtitle: Text('MatrixSessionAuth (GMT+7)'),
                ),
                const ListTile(
                  leading: Icon(Icons.terminal),
                  title: Text('RouterOS API'),
                  subtitle: Text('Port 8728 / SSH Ready'),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.settings_outlined),
                  title: const Text('Pengaturan Koneksi'),
                  onTap: () => Navigator.pop(context),
                ),
              ],
            ),
          ),

          // Tombol Logout
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.tonalIcon(
                  onPressed: onLogout,
                  icon: const Icon(Icons.logout),
                  label: const Text('Keluar Sesi'),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _defaultUserBanner(ColorScheme scheme) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [scheme.secondary, scheme.tertiary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
    );
  }
}
