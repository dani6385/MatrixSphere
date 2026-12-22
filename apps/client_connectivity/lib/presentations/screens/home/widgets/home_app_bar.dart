import 'package:flutter/material.dart';

class HomeAppBar extends StatelessWidget implements PreferredSizeWidget {
  const HomeAppBar({
    super.key,
    required this.title,
    this.subtitle,
    this.unreadNotifications = 0,
    this.onNotificationTap,
    this.onEndDrawerTap,
  });

  final String title;
  final String? subtitle;
  final int unreadNotifications;
  final VoidCallback? onNotificationTap;
  final VoidCallback? onEndDrawerTap;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AppBar(
      elevation: 0,
      scrolledUnderElevation: 2,
      leading: Builder(
        builder: (context) => IconButton(
          tooltip: 'Menu Seller',
          icon: const Icon(Icons.menu_rounded),
          onPressed: () => Scaffold.of(context).openDrawer(),
        ),
      ),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
            overflow: TextOverflow.ellipsis,
          ),
          if (subtitle != null && subtitle!.isNotEmpty)
            Text(
              subtitle!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              overflow: TextOverflow.ellipsis,
            ),
        ],
      ),
      actions: [
        IconButton(
          tooltip: 'Notifikasi',
          onPressed: onNotificationTap,
          icon: Badge(
            isLabelVisible: unreadNotifications > 0,
            label: Text(
              unreadNotifications > 99 ? '99+' : '$unreadNotifications',
            ),
            child: const Icon(Icons.notifications_outlined),
          ),
        ),
        Builder(
          builder: (context) => IconButton(
            tooltip: 'Profil User',
            icon: const Icon(Icons.account_circle_outlined),
            onPressed: onEndDrawerTap ?? () => Scaffold.of(context).openEndDrawer(),
          ),
        ),
        const SizedBox(width: 4),
      ],
    );
  }
}
