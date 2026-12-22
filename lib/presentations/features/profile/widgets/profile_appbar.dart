import 'package:flutter/material.dart';

class UserProfileAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final VoidCallback? onEditPressed;

  const UserProfileAppBar({
    super.key,
    this.title = 'Profil',
    this.onEditPressed,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      title: Text(title),
      actions: [
        if (onEditPressed != null)
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            tooltip: 'Edit Profil',
            onPressed: onEditPressed,
          ),
      ],
    );
  }
}
