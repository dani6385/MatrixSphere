import 'package:client_connectivity/presentations/screens/topup/data/topup_data.dart';
import 'package:flutter/material.dart';

class TopupAppBar extends StatelessWidget implements PreferredSizeWidget {
  const TopupAppBar({
    super.key,
    required this.balanceIdr,
    this.isSubmitting = false,
    this.onOpenMainDrawer,
    this.onOpenEndDrawer,
    this.onHistoryTap,
  });

  final int balanceIdr;
  final bool isSubmitting;
  final VoidCallback? onOpenMainDrawer;
  final VoidCallback? onOpenEndDrawer;
  final VoidCallback? onHistoryTap;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AppBar(
      elevation: 0,
      scrolledUnderElevation: 2,
      leading: IconButton(
        tooltip: 'Menu Seller',
        icon: const Icon(Icons.menu_rounded),
        onPressed: onOpenMainDrawer ??
            () => Scaffold.of(context).openDrawer(),
      ),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Topup Client Connect',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            'Saldo: ${formatRupiah(balanceIdr)}',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
      actions: [
        if (isSubmitting)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 12),
            child: Center(
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          )
        else
          IconButton(
            tooltip: 'Riwayat Topup',
            icon: const Icon(Icons.receipt_long_outlined),
            onPressed: onHistoryTap,
          ),
        IconButton(
          tooltip: 'Profil User',
          icon: const Icon(Icons.account_circle_outlined),
          onPressed: onOpenEndDrawer ??
              () => Scaffold.of(context).openEndDrawer(),
        ),
        const SizedBox(width: 4),
      ],
    );
  }
}
