import 'package:flutter/material.dart';
import '../data/profile_data.dart';

class ProfileBody extends StatelessWidget {
  final UserProfileData data;
  final VoidCallback? onLogoutPressed;
  final VoidCallback? onPickPhoto;
  final VoidCallback? onPickBanner;
  final bool isUploadingPhoto;
  final bool isUploadingBanner;

  const ProfileBody({
    super.key,
    required this.data,
    this.onLogoutPressed,
    this.onPickPhoto,
    this.onPickBanner,
    this.isUploadingPhoto = false,
    this.isUploadingBanner = false,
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
                if (onPickBanner != null)
                  Positioned(
                    right: 12,
                    top: 12,
                    child: Material(
                      color: Colors.black54,
                      shape: const CircleBorder(),
                      child: IconButton(
                        tooltip: 'Ganti banner',
                        onPressed: isUploadingBanner ? null : onPickBanner,
                        icon: isUploadingBanner
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(
                                Icons.photo_camera_outlined,
                                size: 20,
                                color: Colors.white,
                              ),
                      ),
                    ),
                  ),
                Positioned(
                  left: 16,
                  bottom: 0,
                  child: Stack(
                    children: [
                      CircleAvatar(
                        radius: 48,
                        backgroundColor: colorScheme.surface,
                        child: CircleAvatar(
                          radius: 44,
                          backgroundImage: NetworkImage(data.avatarUrl),
                          onBackgroundImageError: (_, _) {},
                        ),
                      ),
                      if (onPickPhoto != null)
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: Material(
                            color: colorScheme.primary,
                            shape: const CircleBorder(),
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: isUploadingPhoto ? null : onPickPhoto,
                              child: Padding(
                                padding: const EdgeInsets.all(6),
                                child: isUploadingPhoto
                                    ? const SizedBox(
                                        width: 14,
                                        height: 14,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Icon(
                                        Icons.photo_camera_outlined,
                                        size: 16,
                                        color: Colors.white,
                                      ),
                              ),
                            ),
                          ),
                        ),
                    ],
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
