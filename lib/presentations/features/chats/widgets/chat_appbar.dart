import 'package:flutter/material.dart';

class ChatAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final VoidCallback? onMoreTap;
  final VoidCallback? onMenuDrawerTap;

  const ChatAppBar({
    super.key,
    this.title = 'Chat',
    this.onMoreTap,
    this.onMenuDrawerTap,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: const Color(0xFF0B100D),
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      titleSpacing: 16,
      leading: onMenuDrawerTap == null
          ? null
          : IconButton(
              icon: const Icon(Icons.menu, color: Colors.white),
              tooltip: 'Menu',
              onPressed: onMenuDrawerTap,
            ),
      title: Text(
        title,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 24,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.3,
        ),
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.more_vert, color: Colors.white),
          tooltip: 'Opsi lainnya',
          onPressed: onMoreTap ?? () {},
        ),
      ],
    );
  }
}

