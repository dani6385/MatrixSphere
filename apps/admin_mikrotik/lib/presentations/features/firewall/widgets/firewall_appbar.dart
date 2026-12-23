import 'package:flutter/material.dart';

class FirewallAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final int activeCount;
  final int totalCount;
  final bool isSearching;
  final bool isSyncing;
  final VoidCallback? onOpenDrawer;
  final VoidCallback? onToggleSearch;
  final VoidCallback? onAddRule;
  final VoidCallback? onRefresh;

  const FirewallAppBar({
    super.key,
    this.title = 'Firewall & NAT',
    this.activeCount = 0,
    this.totalCount = 0,
    this.isSearching = false,
    this.isSyncing = false,
    this.onOpenDrawer,
    this.onToggleSearch,
    this.onAddRule,
    this.onRefresh,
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
          tooltip: 'Menu Navigasi',
          onPressed: onOpenDrawer ?? () => Scaffold.of(ctx).openDrawer(),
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
            '$activeCount Active / $totalCount Rules • GMT+7',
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
          tooltip: isSearching ? 'Tutup Pencarian' : 'Cari Rule',
          onPressed: onToggleSearch,
        ),
        IconButton(
          icon: const Icon(Icons.add_moderator_outlined),
          tooltip: 'Tambah Firewall Rule',
          onPressed: onAddRule,
        ),
        if (isSyncing)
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
            icon: const Icon(Icons.refresh),
            tooltip: 'Sync Firewall',
            onPressed: onRefresh,
          ),
      ],
    );
  }
}
