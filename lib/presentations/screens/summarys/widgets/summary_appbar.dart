import 'package:flutter/material.dart';

class SummaryAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final int pendingTopupCount;
  final VoidCallback? onRefresh;
  final VoidCallback? onOpenTopupVerification;

  const SummaryAppBar({
    super.key,
    this.title = 'Ringkasan Pendapatan',
    this.pendingTopupCount = 0,
    this.onRefresh,
    this.onOpenTopupVerification,
  });

  @override
  Widget build(BuildContext context) {
    return AppBar(
      title: Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      centerTitle: true,
      elevation: 0,
      leading: Builder(
        builder: (context) => IconButton(
          icon: const Icon(Icons.menu),
          tooltip: 'Menu Utama',
          onPressed: () => Scaffold.of(context).openDrawer(),
        ),
      ),
      actions: [
        if (onOpenTopupVerification != null)
          IconButton(
            icon: Badge(
              isLabelVisible: pendingTopupCount > 0,
              label: Text(
                pendingTopupCount > 99 ? '99+' : '$pendingTopupCount',
              ),
              child: const Icon(Icons.account_balance_wallet_outlined),
            ),
            tooltip: 'Verifikasi Top Up Saldo',
            onPressed: onOpenTopupVerification,
          ),
        if (onRefresh != null)
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Perbarui Grafik',
            onPressed: onRefresh,
          ),
        Builder(
          builder: (context) => IconButton(
            icon: const Icon(Icons.tune),
            tooltip: 'Filter Periode',
            onPressed: () => Scaffold.of(context).openEndDrawer(),
          ),
        ),
      ],
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}
