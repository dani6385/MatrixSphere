import 'package:flutter/material.dart';
import 'profile_data.dart';

class ProfileBody extends StatelessWidget {
  final UserProfileData data;
  final VoidCallback? onLogoutPressed;

  const ProfileBody({
    super.key,
    required this.data,
    this.onLogoutPressed,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return SafeArea(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          // Banner & Foto Profil
          SizedBox(
            height: 230,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  bottom: 44,
                  child: Image.network(
                    data.bannerUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(
                      color: colorScheme.primary,
                    ),
                  ),
                ),
                Positioned.fill(
                  bottom: 44,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.15),
                          Colors.black.withValues(alpha: 0.55),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 16,
                  bottom: 0,
                  child: CircleAvatar(
                    radius: 48,
                    backgroundColor: colorScheme.surface,
                    child: CircleAvatar(
                      radius: 44,
                      backgroundImage: NetworkImage(data.avatarUrl),
                      onBackgroundImageError: (_, _) {},
                    ),
                  ),
                ),
                Positioned(
                  right: 16,
                  bottom: 56,
                  child: Chip(
                    label: Text(data.isActive ? 'Aktif' : 'Nonaktif'),
                    visualDensity: VisualDensity.compact,
                  ),
                ),
              ],
            ),
          ),

          // Identitas Utama
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  data.name,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  data.role,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                ),
              ],
            ),
          ),

          // Detail Informasi
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.email_outlined),
                    title: const Text('Email'),
                    subtitle: Text(data.email),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.phone_outlined),
                    title: const Text('Telepon'),
                    subtitle: Text(data.phone),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.apartment_outlined),
                    title: const Text('Departemen'),
                    subtitle: Text(data.department),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.location_on_outlined),
                    title: const Text('Lokasi'),
                    subtitle: Text(data.location),
                  ),
                ],
              ),
            ),
          ),

          // Tombol Keluar
          if (onLogoutPressed != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              child: OutlinedButton.icon(
                onPressed: onLogoutPressed,
                icon: const Icon(Icons.logout, color: Colors.red),
                label: const Text(
                  'Keluar',
                  style: TextStyle(color: Colors.red),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
