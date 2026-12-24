import 'package:flutter/material.dart';
import 'package:shared_core/shared_core.dart';

class HotspotAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final int activeCount;
  final int totalCount;
  final bool isSearching;
  final SyncController? syncController;
  final VoidCallback? onOpenDrawer;
  final VoidCallback? onToggleSearch;
  final VoidCallback? onRefresh;
  final VoidCallback? onDisconnectAll;

  const HotspotAppBar({
    super.key,
    this.title = 'Hotspot Active',
    this.activeCount = 0,
    this.totalCount = 0,
    this.isSearching = false,
    this.syncController,
    this.onOpenDrawer,
    this.onToggleSearch,
    this.onRefresh,
    this.onDisconnectAll,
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
            '$activeCount Active / $totalCount Users • GMT+7',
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
          tooltip: isSearching ? 'Tutup Pencarian' : 'Cari User Hotspot',
          onPressed: onToggleSearch,
        ),
        _buildSyncAction(),
      ],
    );
  }
  Widget _buildSyncAction() {
    final controller = syncController;

    Widget buildButton(bool syncing) {
      if (syncing) {
        return const Padding(
          padding: EdgeInsets.symmetric(horizontal: 12),
          child: Center(
            child: SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
        );
      }

      return IconButton(
        icon: const Icon(Icons.refresh),
        tooltip: 'Sync Bridges',
        onPressed: onRefresh,
      );
    }

    if (controller == null) return buildButton(false);

    return ListenableBuilder(
      listenable: controller,
      builder: (_, _) => buildButton(controller.isSyncing),
    );
  }
}
