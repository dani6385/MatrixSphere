import 'package:flutter/material.dart';

class VoucherAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final int availableCount;
  final int totalCount;
  final bool isSearching;
  final VoidCallback? onToggleSearch;
  final VoidCallback? onCreateVoucher;
  final VoidCallback? onRefresh;
  final VoidCallback? onOpenEndDrawer;

  const VoucherAppBar({
    super.key,
    this.title = 'Voucher Mikrotik',
    this.availableCount = 0,
    this.totalCount = 0,
    this.isSearching = false,
    this.onToggleSearch,
    this.onCreateVoucher,
    this.onRefresh,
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
          tooltip: 'Menu Voucher',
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
            '$availableCount Ready / $totalCount Total • GMT+7',
            style: TextStyle(
              fontSize: 11,
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
      actions: [
        IconButton(
          icon: Icon(isSearching ? Icons.close : Icons.search),
          tooltip: isSearching ? 'Tutup Pencarian' : 'Cari Voucher',
          onPressed: onToggleSearch,
        ),
        IconButton(
          icon: const Icon(Icons.add_card_outlined),
          tooltip: 'Generate Voucher',
          onPressed: onCreateVoucher,
        ),
        IconButton(
          icon: const Icon(Icons.refresh),
          tooltip: 'Sync Voucher',
          onPressed: onRefresh,
        ),
        Builder(
          builder: (ctx) => IconButton(
            icon: const Icon(Icons.confirmation_number_outlined),
            tooltip: 'Detail Voucher',
            onPressed: onOpenEndDrawer ?? () => Scaffold.of(ctx).openEndDrawer(),
          ),
        ),
      ],
    );
  }
}
