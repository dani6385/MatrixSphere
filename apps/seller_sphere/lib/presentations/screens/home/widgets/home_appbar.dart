import 'package:flutter/material.dart';
import 'package:seller_sphere/presentations/screens/home/data/home_data.dart';

class HomeAppBar extends StatelessWidget implements PreferredSizeWidget {
  final int unreadChats;
  final int unreadNotifications;
  final VoidCallback? onOpenChats;
  final VoidCallback? onOpenNotifications;

  const HomeAppBar({
    super.key,
    this.unreadChats = 0,
    required this.unreadNotifications,
    this.onOpenChats,
    this.onOpenNotifications,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return AppBar(
      elevation: 0,
      backgroundColor: colorScheme.surface,
      surfaceTintColor: colorScheme.surfaceTint,
      leading: Builder(
        builder: (context) => IconButton(
          tooltip: 'Menu Toko',
          icon: const Icon(Icons.menu_rounded),
          onPressed: () => Scaffold.of(context).openDrawer(),
        ),
      ),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            HomeData.storeName,
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            HomeData.storeTier,
            style: TextStyle(
              fontSize: 11,
              color: colorScheme.primary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
      actions: [
        IconButton(
          tooltip: 'Chats',
          icon: Badge(
            isLabelVisible: unreadChats > 0,
            label: Text(unreadChats > 99 ? '99+' : '$unreadChats'),
            child: const Icon(Icons.chat_bubble_outline_rounded),
          ),
          onPressed: onOpenChats,
        ),
        IconButton(
          tooltip: 'Notifikasi',
          icon: Badge(
            isLabelVisible: unreadNotifications > 0,
            label: Text(
              unreadNotifications > 99 ? '99+' : '$unreadNotifications',
            ),
            child: const Icon(Icons.notifications_none_rounded),
          ),
          onPressed: onOpenNotifications,
        ),
        Builder(
          builder: (context) => IconButton(
            tooltip: 'Menu Profil & Aksi',
            icon: const Icon(Icons.menu_open_rounded),
            onPressed: () => Scaffold.of(context).openEndDrawer(),
          ),
        ),
        const SizedBox(width: 4),
      ],
    );
  }
}
