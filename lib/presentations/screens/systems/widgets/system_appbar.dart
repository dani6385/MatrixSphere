import 'package:flutter/material.dart';

class SystemAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final int criticalCount;
  final bool isSearching;
  final bool isSyncing;
  final TextEditingController? searchController;
  final ValueChanged<String>? onSearchChanged;
  final VoidCallback? onToggleSearch;
  final VoidCallback? onRefresh;
  final VoidCallback? onOpenMainDrawer;
  final VoidCallback? onOpenEndDrawer;

  const SystemAppBar({
    super.key,
    this.title = 'System Moderation',
    this.criticalCount = 0,
    this.isSearching = false,
    this.isSyncing = false,
    this.searchController,
    this.onSearchChanged,
    this.onToggleSearch,
    this.onRefresh,
    this.onOpenMainDrawer,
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
      leading: Builder(
        builder: (ctx) => IconButton(
          icon: const Icon(Icons.menu),
          tooltip: 'Menu Sistem',
          onPressed:
              onOpenMainDrawer ?? () => Scaffold.of(ctx).openDrawer(),
        ),
      ),
      title: isSearching
          ? TextField(
              controller: searchController,
              autofocus: true,
              textInputAction: TextInputAction.search,
              decoration: const InputDecoration(
                hintText: 'Cari toko, seller, atau catatan...',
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
                        'Pelacakan Pelanggaran & Rating Seller',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                      ),
                    ],
                  ),
                ),
                if (criticalCount > 0)
                  Container(
                    margin: const EdgeInsets.only(left: 8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.errorContainer,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '$criticalCount Kritis',
                      style: TextStyle(
                        color: scheme.onErrorContainer,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
      actions: [
        if (onToggleSearch != null)
          IconButton(
            icon: Icon(isSearching ? Icons.close : Icons.search),
            tooltip: isSearching ? 'Tutup pencarian' : 'Cari seller',
            onPressed: onToggleSearch,
          ),
        if (!isSearching && onRefresh != null)
          IconButton(
            icon: const Icon(Icons.sync),
            tooltip: 'Sinkronkan data sistem',
            onPressed: isSyncing ? null : onRefresh,
          ),
        Builder(
          builder: (ctx) => IconButton(
            icon: const Icon(Icons.tune),
            tooltip: 'Menu Konfigurasi',
            onPressed:
                onOpenEndDrawer ?? () => Scaffold.of(ctx).openEndDrawer(),
          ),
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
