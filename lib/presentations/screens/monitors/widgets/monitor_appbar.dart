import 'package:flutter/material.dart';

class MonitorAppBar extends StatelessWidget
    implements PreferredSizeWidget {
  final String title;
  final bool isSearching;
  final bool isRefreshing;
  final int totalFilteredCount;
  final TextEditingController? searchController;
  final ValueChanged<String>? onSearchChanged;
  final VoidCallback? onToggleSearch;
  final VoidCallback? onRefresh;
  final VoidCallback? onOpenEndDrawer;

  const MonitorAppBar({
    super.key,
    this.title = 'Matrix Monitor',
    this.isSearching = false,
    this.isRefreshing = false,
    this.totalFilteredCount = 0,
    this.searchController,
    this.onSearchChanged,
    this.onToggleSearch,
    this.onRefresh,
    this.onOpenEndDrawer,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight + 2);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return AppBar(
      elevation: 0,
      scrolledUnderElevation: 2,
      title: isSearching
          ? TextField(
              controller: searchController,
              autofocus: true,
              textInputAction: TextInputAction.search,
              decoration: const InputDecoration(
                hintText: 'Cari pesan error, route, UID, atau model...',
                border: InputBorder.none,
              ),
              onChanged: onSearchChanged,
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 18,
                  ),
                ),
                Text(
                  'Mock Hardcoded • $totalFilteredCount item',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                ),
              ],
            ),
      actions: [
        if (onToggleSearch != null)
          IconButton(
            tooltip: isSearching ? 'Tutup pencarian' : 'Cari telemetri',
            icon: Icon(isSearching ? Icons.close : Icons.search),
            onPressed: onToggleSearch,
          ),
        if (!isSearching && onRefresh != null)
          IconButton(
            tooltip: 'Muat ulang data hardcoded',
            icon: const Icon(Icons.refresh),
            onPressed: isRefreshing ? null : onRefresh,
          ),
        Builder(
          builder: (innerContext) => IconButton(
            tooltip: 'Profil & Panel Monitor',
            icon: const Icon(Icons.admin_panel_settings_outlined),
            onPressed: onOpenEndDrawer ??
                () => Scaffold.of(innerContext).openEndDrawer(),
          ),
        ),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(2),
        child: isRefreshing
            ? const LinearProgressIndicator(minHeight: 2)
            : const SizedBox(height: 2),
      ),
    );
  }
}
