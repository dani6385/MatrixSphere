import 'package:flutter/material.dart';

class LiveStreamingAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final bool isLive;
  final bool isSyncing;
  final bool isSearching;
  final int viewerCount;
  final String elapsedLabel;
  final TextEditingController? searchController;
  final ValueChanged<String>? onSearchChanged;
  final VoidCallback? onToggleSearch;
  final VoidCallback? onRefresh;
  final VoidCallback? onOpenEndDrawer;

  const LiveStreamingAppBar({
    super.key,
    this.title = 'Seller Live Studio',
    this.isLive = false,
    this.isSyncing = false,
    this.isSearching = false,
    this.viewerCount = 0,
    this.elapsedLabel = '00:00',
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
                hintText: 'Cari room atau kategori siaran...',
                border: InputBorder.none,
              ),
              onChanged: onSearchChanged,
            )
          : Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 17,
                        ),
                      ),
                      Text(
                        isLive
                            ? 'ON AIR $elapsedLabel • $viewerCount penonton'
                            : 'Siap siaran • Mode Seller',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: isLive
                                  ? const Color(0xFFEF4444)
                                  : scheme.onSurfaceVariant,
                              fontWeight:
                                  isLive ? FontWeight.w700 : FontWeight.w400,
                            ),
                      ),
                    ],
                  ),
                ),
                if (isLive)
                  Container(
                    margin: const EdgeInsets.only(left: 8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFDC2626),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text(
                      'LIVE',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),
              ],
            ),
      actions: [
        if (onToggleSearch != null)
          IconButton(
            icon: Icon(isSearching ? Icons.close : Icons.search),
            tooltip: isSearching ? 'Tutup pencarian' : 'Cari room',
            onPressed: onToggleSearch,
          ),
        if (!isSearching && onRefresh != null)
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Segarkan status siaran',
            onPressed: isSyncing ? null : onRefresh,
          ),
        if (!isSearching && onOpenEndDrawer != null)
          IconButton(
            icon: const Icon(Icons.account_circle_outlined),
            tooltip: 'Profil Seller & Stream Key',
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
