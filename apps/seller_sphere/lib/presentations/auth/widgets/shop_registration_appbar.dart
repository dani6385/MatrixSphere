import 'package:flutter/material.dart';

class ShopRegistrationAppBar extends StatelessWidget
    implements PreferredSizeWidget {
  final String title;
  final String subtitle;
  final VoidCallback? onBack;
  final VoidCallback? onShowHelp;

  const ShopRegistrationAppBar({
    super.key,
    this.title = 'Pendaftaran Toko Seller',
    this.subtitle = 'Menunggu approval Divisi 9 Matrix Sphere',
    this.onBack,
    this.onShowHelp,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight + 4);

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final canPop = Navigator.of(context).canPop();

    return AppBar(
      elevation: 1,
      backgroundColor: colorScheme.surface,
      surfaceTintColor: colorScheme.surfaceTint,
      leading: (onBack != null || canPop)
          ? IconButton(
              icon: const Icon(Icons.arrow_back),
              tooltip: 'Kembali',
              onPressed: onBack ?? () => Navigator.of(context).maybePop(),
            )
          : null,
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
        if (onShowHelp != null)
          IconButton(
            icon: const Icon(Icons.help_outline_rounded),
            tooltip: 'Panduan Pendaftaran',
            onPressed: onShowHelp,
          ),
      ],
    );
  }
}
