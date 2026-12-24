import 'package:flutter/material.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';
import 'package:seller_sphere/presentations/screens/home/data/home_data.dart';

class HomeEndDrawer extends StatelessWidget {
  final List<SellerNotificationItem> notifications;
  final VoidCallback onMarkAllRead;
  final ValueChanged<String> onQuickFilterStock;
  final VoidCallback? onOpenUserProfile;
  final String userName;
  final String userEmail;
  final String? userBannerUrl;
  final String? userPhotoUrl;

  const HomeEndDrawer({
    super.key,
    required this.notifications,
    required this.onMarkAllRead,
    required this.onQuickFilterStock,
    this.onOpenUserProfile,
    this.userName = 'Nama User',
    this.userEmail = 'user@sellersphere.id',
    this.userBannerUrl,
    this.userPhotoUrl,
  });

  void _handleOpenUserProfile(BuildContext context) {
    Navigator.pop(context);
    AppNavigation.pushToUserProfile(context);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Drawer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildUserHeader(context, colorScheme),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Notifikasi & Aksi Cepat',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      TextButton(
                        onPressed: onMarkAllRead,
                        child: const Text('Tandai dibaca'),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ActionChip(
                        label: const Text('Semua Stok'),
                        onPressed: () {
                          Navigator.pop(context);
                          onQuickFilterStock('all');
                        },
                      ),
                      ActionChip(
                        avatar: const Icon(
                          Icons.warning_amber_rounded,
                          size: 16,
                        ),
                        label: const Text('Stok Menipis'),
                        onPressed: () {
                          Navigator.pop(context);
                          onQuickFilterStock('low');
                        },
                      ),
                      ActionChip(
                        avatar: const Icon(Icons.block_rounded, size: 16),
                        label: const Text('Habis'),
                        onPressed: () {
                          Navigator.pop(context);
                          onQuickFilterStock('out');
                        },
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: ListView.separated(
                    padding: EdgeInsets.zero,
                    itemCount: notifications.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final item = notifications[index];
                      return ListTile(
                        tileColor: item.isUnread
                            ? colorScheme.primaryContainer.withValues(
                                alpha: 0.25,
                              )
                            : null,
                        leading: Icon(
                          item.isUnread
                              ? Icons.mark_email_unread_outlined
                              : Icons.drafts_outlined,
                        ),
                        title: Text(
                          item.title,
                          style: TextStyle(
                            fontWeight: item.isUnread
                                ? FontWeight.w700
                                : FontWeight.w500,
                          ),
                        ),
                        subtitle: Text('${item.subtitle}\n${item.timeAgo}'),
                        isThreeLine: true,
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUserHeader(BuildContext context, ColorScheme colorScheme) {
    final hasBanner = userBannerUrl != null && userBannerUrl!.trim().isNotEmpty;
    final hasPhoto = userPhotoUrl != null && userPhotoUrl!.trim().isNotEmpty;

    return Material(
      color: colorScheme.primaryContainer,
      child: InkWell(
        onTap: () => _handleOpenUserProfile(context),
        child: SizedBox(
          height: 196,
          width: double.infinity,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (hasBanner)
                Image.network(
                  userBannerUrl!,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => _fallbackBanner(colorScheme),
                )
              else
                _fallbackBanner(colorScheme),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.16),
                      Colors.black.withValues(alpha: 0.72),
                    ],
                  ),
                ),
              ),
              SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Container(
                            width: 58,
                            height: 58,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: colorScheme.surface,
                              border: Border.all(color: Colors.white, width: 2),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: hasPhoto
                                ? Image.network(
                                    userPhotoUrl!,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) => Icon(
                                      Icons.person_rounded,
                                      size: 30,
                                      color: colorScheme.primary,
                                    ),
                                  )
                                : Icon(
                                    Icons.person_rounded,
                                    size: 30,
                                    color: colorScheme.primary,
                                  ),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.45),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.3),
                              ),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'User Profile',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                SizedBox(width: 4),
                                Icon(
                                  Icons.chevron_right_rounded,
                                  color: Colors.white,
                                  size: 16,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        userName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        userEmail,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _fallbackBanner(ColorScheme colorScheme) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [colorScheme.secondary, colorScheme.primaryContainer],
        ),
      ),
    );
  }
}
