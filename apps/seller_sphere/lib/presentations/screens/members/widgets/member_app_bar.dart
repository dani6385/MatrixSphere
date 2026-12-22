import 'package:flutter/material.dart';

class MemberAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final int activeCount;
  final int totalCount;
  final bool isSearching;
  final VoidCallback? onToggleSearch;
  final VoidCallback? onRefresh;
  final VoidCallback? onOpenEndDrawer;

  const MemberAppBar({
    super.key,
    this.title = 'Member Mikrotik',
    this.activeCount = 0,
    this.totalCount = 0,
    this.isSearching = false,
    this.onToggleSearch,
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
          tooltip: 'Menu Member',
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
            '$activeCount Active / $totalCount Total • GMT+7',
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
          tooltip: isSearching ? 'Tutup Pencarian' : 'Cari Member',
          onPressed: onToggleSearch,
        ),
        IconButton(
          icon: const Icon(Icons.refresh),
          tooltip: 'Sync Member',
          onPressed: onRefresh,
        ),
        Builder(
          builder: (ctx) => IconButton(
            icon: const Icon(Icons.badge_outlined),
            tooltip: 'Detail Member',
            onPressed: onOpenEndDrawer ?? () => Scaffold.of(ctx).openEndDrawer(),
          ),
        ),
      ],
    );
  }
}
