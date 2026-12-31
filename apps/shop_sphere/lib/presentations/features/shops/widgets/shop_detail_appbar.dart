import 'package:flutter/material.dart';

class ShopDetailAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final String subtitle;
  final VoidCallback onOpenCompanyProfile;
  final VoidCallback onOpenCart;

  const ShopDetailAppBar({
    super.key,
    required this.title,
    required this.subtitle,
    required this.onOpenCompanyProfile,
    required this.onOpenCart,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppBar(
      titleSpacing: 0,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          if (subtitle.trim().isNotEmpty)
            Text(
              subtitle.trim(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
        ],
      ),
      actions: [
        IconButton(
          tooltip: 'Profil Toko',
          onPressed: onOpenCompanyProfile,
          icon: const Icon(Icons.info_outline_rounded),
        ),
        IconButton(
          tooltip: 'Keranjang',
          onPressed: onOpenCart,
          icon: const Icon(Icons.shopping_cart_outlined),
        ),
      ],
    );
  }
}
