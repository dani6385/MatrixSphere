import 'package:flutter/material.dart';

class AccountAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final String subtitle;
  final bool isEditing;
  final VoidCallback? onToggleEdit;
  final VoidCallback? onSave;
  final VoidCallback? onOpenEndDrawer;

  const AccountAppBar({
    super.key,
    this.title = 'Account Mikrotik',
    this.subtitle = 'MatrixSessionAuth • GMT+7',
    this.isEditing = false,
    this.onToggleEdit,
    this.onSave,
    this.onOpenEndDrawer,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight + 4);

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return AppBar(
      elevation: 1,
      backgroundColor: colorScheme.surface,
      surfaceTintColor: colorScheme.surfaceTint,
      leading: Builder(
        builder: (ctx) => IconButton(
          icon: const Icon(Icons.menu),
          tooltip: 'Menu Akun',
          onPressed: () => Scaffold.of(ctx).openDrawer(),
        ),
      ),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: 11,
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
      actions: [
        if (isEditing)
          IconButton(
            icon: const Icon(Icons.check),
            tooltip: 'Simpan Perubahan',
            onPressed: onSave,
          )
        else
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            tooltip: 'Edit Akun',
            onPressed: onToggleEdit,
          ),
        Builder(
          builder: (ctx) => IconButton(
            icon: const Icon(Icons.manage_accounts_outlined),
            tooltip: 'Detail Account',
            onPressed: onOpenEndDrawer ?? () => Scaffold.of(ctx).openEndDrawer(),
          ),
        ),
      ],
    );
  }
}
