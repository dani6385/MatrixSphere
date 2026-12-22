import 'package:flutter/material.dart';

class CompanyProfileAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final VoidCallback? onEditPressed;
  final VoidCallback? onSharePressed;

  const CompanyProfileAppBar({
    super.key,
    this.title = 'Profil Perusahaan',
    this.onEditPressed,
    this.onSharePressed,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      title: Text(title),
      actions: [
        if (onSharePressed != null)
          IconButton(
            icon: const Icon(Icons.share_outlined),
            tooltip: 'Bagikan Profil',
            onPressed: onSharePressed,
          ),
        if (onEditPressed != null)
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            tooltip: 'Edit Profil Perusahaan',
            onPressed: onEditPressed,
          ),
      ],
    );
  }
}
