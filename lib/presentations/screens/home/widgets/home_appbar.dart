import 'package:flutter/material.dart';

class HomeAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final int unreadChatCount;
  final int unreadNotificationCount;
  final VoidCallback? onChatPressed;
  final VoidCallback? onNotificationPressed;
  final VoidCallback? onEndDrawerPressed;

  const HomeAppBar({
    super.key,
    this.title = 'Matrix Sphere',
    this.unreadChatCount = 0,
    this.unreadNotificationCount = 0,
    this.onChatPressed,
    this.onNotificationPressed,
    this.onEndDrawerPressed,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
  Widget _buildBadgeIcon({
    required IconData icon,
    required int count,
    required String tooltip,
    VoidCallback? onPressed,
  }) {
    final iconWidget = IconButton(
      icon: Icon(icon),
      tooltip: tooltip,
      onPressed: onPressed,
    );

    if (count <= 0) return iconWidget;

    return Badge(
      label: Text(count > 99 ? '99+' : '$count'),
      offset: const Offset(-6, 6),
      child: iconWidget,
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppBar(
      title: Text(title),
      actions: [
        _buildBadgeIcon(
          icon: Icons.chat_bubble_outline,
          count: unreadChatCount,
          tooltip: 'Chat',
          onPressed: onChatPressed,
        ),
        _buildBadgeIcon(
          icon: Icons.notifications_outlined,
          count: unreadNotificationCount,
          tooltip: 'Notifikasi',
          onPressed: onNotificationPressed,
        ),
        Builder(
          builder: (innerContext) => IconButton(
            icon: const Icon(Icons.account_circle_outlined),
            tooltip: 'Profil & Menu',
            onPressed:
                onEndDrawerPressed ??
                () => Scaffold.of(innerContext).openEndDrawer(),
          ),
        ),
      ],
    );
  }
}
