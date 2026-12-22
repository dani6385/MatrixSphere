import 'package:flutter/material.dart';

class ManagementUserAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final VoidCallback? onEditPressed;
  final VoidCallback? onDeletePressed;

  const ManagementUserAppBar({
    super.key,
    this.title = 'Detail Pekerja',
    this.onEditPressed,
    this.onDeletePressed,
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
            tooltip: 'Edit Pekerja',
            onPressed: onEditPressed,
          ),
        if (onDeletePressed != null)
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Hapus Pekerja',
            onPressed: onDeletePressed,
          ),
      ],
    );
  }
}
