import 'package:flutter/material.dart';

class ProfileHeaderBanner extends StatelessWidget {
  final String bannerUrl;
  final String photoUrl;
  final double topPadding;
  final VoidCallback onBack;
  final VoidCallback onEditTap;

  const ProfileHeaderBanner({
    super.key,
    required this.bannerUrl,
    required this.photoUrl,
    required this.topPadding,
    required this.onBack,
    required this.onEditTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Stack(
      clipBehavior: Clip.none,
      children: [
        SizedBox(
          height: 205 + topPadding,
          width: double.infinity,
          child: bannerUrl.isNotEmpty
              ? Image.network(
                  bannerUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(
                    color: theme.colorScheme.primaryContainer,
                  ),
                )
              : Container(color: theme.colorScheme.primaryContainer),
        ),
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withValues(alpha: 0.35),
                  Colors.black.withValues(alpha: 0.10),
                ],
              ),
            ),
          ),
        ),
        Positioned(
          top: topPadding + 8,
          left: 12,
          right: 12,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Material(
                color: Colors.black.withValues(alpha: 0.35),
                shape: const CircleBorder(),
                child: IconButton(
                  onPressed: onBack,
                  icon: const Icon(
                    Icons.arrow_back_rounded,
                    color: Colors.white,
                  ),
                  tooltip: 'Kembali',
                ),
              ),
              Material(
                color: Colors.black.withValues(alpha: 0.35),
                shape: const CircleBorder(),
                child: IconButton(
                  onPressed: onEditTap,
                  icon: const Icon(
                    Icons.edit_outlined,
                    color: Colors.white,
                  ),
                  tooltip: 'Edit Profil',
                ),
              ),
            ],
          ),
        ),
        Positioned(
          left: 20,
          bottom: -42,
          child: CircleAvatar(
            radius: 44,
            backgroundColor: theme.colorScheme.surface,
            child: CircleAvatar(
              radius: 40,
              backgroundImage: photoUrl.isNotEmpty ? NetworkImage(photoUrl) : null,
              child: photoUrl.isEmpty
                  ? const Icon(Icons.person_rounded, size: 38)
                  : null,
            ),
          ),
        ),
        Positioned(
          right: 16,
          bottom: -20,
          child: FilledButton.tonalIcon(
            onPressed: onEditTap,
            icon: const Icon(Icons.edit_outlined, size: 18),
            label: const Text('Edit Profil'),
          ),
        ),
      ],
    );
  }
}