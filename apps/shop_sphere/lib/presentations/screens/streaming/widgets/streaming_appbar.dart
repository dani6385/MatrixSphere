import 'package:flutter/material.dart';

class StreamingAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final int onlineCount;
  final int totalCount;
  final bool isSearching;
  final bool onlyOnline;
  final bool isSyncing;
  final TextEditingController? searchController;
  final ValueChanged<String>? onSearchChanged;
  final VoidCallback? onToggleSearch;
  final VoidCallback? onToggleOnlyOnline;
  final VoidCallback? onRefresh;
  final VoidCallback? onOpenEndDrawer;

  const StreamingAppBar({
    super.key,
    this.title = 'Live Streaming',
    this.onlineCount = 0,
    this.totalCount = 0,
    this.isSearching = false,
    this.onlyOnline = false,
    this.isSyncing = false,
    this.searchController,
    this.onSearchChanged,
    this.onToggleSearch,
    this.onToggleOnlyOnline,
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
                hintText: 'Cari kamera, lokasi, atau node...',
                border: InputBorder.none,
              ),
              onChanged: onSearchChanged,
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
                ),
                Text(
                  '$onlineCount/$totalCount channel aktif',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                ),
              ],
            ),
      actions: [
        if (onToggleSearch != null)
          IconButton(
            icon: Icon(isSearching ? Icons.close : Icons.search),
            tooltip: isSearching ? 'Tutup pencarian' : 'Cari channel',
            onPressed: onToggleSearch,
          ),
        if (!isSearching && onToggleOnlyOnline != null)
          IconButton(
            icon: Icon(
              onlyOnline ? Icons.sensors : Icons.sensors_off_outlined,
              color: onlyOnline ? Colors.green : null,
            ),
            tooltip: onlyOnline ? 'Tampilkan semua' : 'Hanya online',
            onPressed: onToggleOnlyOnline,
          ),
        if (!isSearching && onRefresh != null)
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Segarkan stream',
            onPressed: isSyncing ? null : onRefresh,
          ),
        if (!isSearching && onOpenEndDrawer != null)
          IconButton(
            icon: const Icon(Icons.account_circle_outlined),
            tooltip: 'Profil & Panel',
            onPressed: onOpenEndDrawer,
          ),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(2),
        child: isSyncing
            ? const LinearProgressIndicator(minHeight: 2)
            : const SizedBox(height: 2),
      ),
    );
  }
}
