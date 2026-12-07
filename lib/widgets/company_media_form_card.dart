import 'package:flutter/material.dart';
import 'package:shared_ui/shared_ui.dart';

class CompanyMediaFormCard extends StatelessWidget {
  final String bannerUrl;
  final String logoUrl;
  final String profilePhotoUrl;
  final bool isBusy;
  final VoidCallback onPickBanner;
  final VoidCallback onPickLogo;

  const CompanyMediaFormCard({
    super.key,
    required this.bannerUrl,
    required this.logoUrl,
    required this.profilePhotoUrl,
    required this.isBusy,
    required this.onPickBanner,
    required this.onPickLogo,
  });

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 170,
            width: double.infinity,
            child: Stack(
              fit: StackFit.expand,
              children: [
                bannerUrl.isNotEmpty
                    ? Image.network(
                        bannerUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Container(
                          color: colorScheme.surfaceContainerHighest,
                          child: const Icon(
                            Icons.broken_image_outlined,
                            size: 36,
                          ),
                        ),
                      )
                    : Container(
                        color: colorScheme.surfaceContainerHighest,
                        child: Icon(
                          Icons.panorama_outlined,
                          size: 40,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                Positioned(
                  right: 10,
                  bottom: 10,
                  child: FilledButton.tonalIcon(
                    onPressed: isBusy ? null : onPickBanner,
                    icon: const Icon(Icons.photo_library_outlined, size: 18),
                    label: const Text('Ubah Banner'),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                CircleAvatar(
                  radius: 36,
                  backgroundColor: colorScheme.primaryContainer,
                  backgroundImage:
                      logoUrl.isNotEmpty ? NetworkImage(logoUrl) : null,
                  child: logoUrl.isEmpty
                      ? Icon(
                          Icons.apartment,
                          size: 32,
                          color: colorScheme.primary,
                        )
                      : null,
                ),
                const SizedBox(width: 14),
                CircleAvatar(
                  radius: 36,
                  backgroundColor: colorScheme.secondaryContainer,
                  backgroundImage: profilePhotoUrl.isNotEmpty
                      ? NetworkImage(profilePhotoUrl)
                      : null,
                  child: profilePhotoUrl.isEmpty
                      ? Icon(
                          Icons.person_outline,
                          size: 32,
                          color: colorScheme.secondary,
                        )
                      : null,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Logo & Banner Perusahaan',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Gambar dikompres otomatis sebelum diunggah ke ImgBB.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: isBusy ? null : onPickLogo,
                        icon: const Icon(Icons.camera_alt_outlined, size: 18),
                        label: const Text('Pilih Logo'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}