import 'package:flutter/material.dart';

class ProfileAppbar extends StatelessWidget {
  final String displayName;
  final String subtitle;
  final String? avatarUrl;
  final String? bannerUrl;
  final VoidCallback? onEditTap;
  final VoidCallback? onBackTap;

  const ProfileAppbar({
    super.key,
    required this.displayName,
    required this.subtitle,
    this.avatarUrl,
    this.bannerUrl,
    this.onEditTap,
    this.onBackTap,
  });

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).colorScheme.primary;
    final hasBanner = bannerUrl != null && bannerUrl!.trim().isNotEmpty;
    final hasAvatar = avatarUrl != null && avatarUrl!.trim().isNotEmpty;

    return SliverAppBar(
      expandedHeight: 230,
      pinned: true,
      backgroundColor: primaryColor,
      foregroundColor: Colors.white,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back),
        onPressed: onBackTap ?? () => Navigator.of(context).maybePop(),
      ),
      actions: [
        if (onEditTap != null)
          IconButton(
            tooltip: 'Edit Profil',
            icon: const Icon(Icons.edit_outlined, color: Colors.white),
            onPressed: onEditTap,
          ),
      ],
      flexibleSpace: FlexibleSpaceBar(
        collapseMode: CollapseMode.parallax,
        background: Stack(
          fit: StackFit.expand,
          children: [
            if (hasBanner)
              Image.network(
                bannerUrl!.trim(),
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Container(color: primaryColor),
              )
            else
              Container(color: primaryColor),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.25),
                    Colors.black.withValues(alpha: 0.78),
                  ],
                ),
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 48, 20, 18),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 36,
                          backgroundColor: Colors.white,
                          child: hasAvatar
                              ? ClipOval(
                                  child: Image.network(
                                    avatarUrl!.trim(),
                                    width: 72,
                                    height: 72,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) => Icon(
                                      Icons.person,
                                      size: 40,
                                      color: primaryColor,
                                    ),
                                  ),
                                )
                              : Icon(
                                  Icons.person,
                                  size: 40,
                                  color: primaryColor,
                                ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                displayName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                subtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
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
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}