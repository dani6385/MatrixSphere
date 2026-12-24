import 'package:flutter/material.dart';
import 'package:shared_core/core/sync_controller.dart';

class AttendanceAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final int checkedInUidCount;
  final int totalWorkers;
  final bool isSearching;
  final SyncController? syncController;
  final VoidCallback? onToggleSearch;
  final VoidCallback? onRefresh;

  const AttendanceAppBar({
    super.key,
    this.title = 'Daftar Kehadiran (UID)',
    this.checkedInUidCount = 0,
    this.totalWorkers = 0,
    this.isSearching = false,
    this.syncController,
    this.onToggleSearch,
    this.onRefresh,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight + 4);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return AppBar(
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          Text(
            '$checkedInUidCount/$totalWorkers UID Tercatat • GMT+7',
            style: TextStyle(
              fontSize: 11,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
      leading: Builder(
        builder: (ctx) => IconButton(
          icon: const Icon(Icons.menu),
          tooltip: 'Menu Attendance',
          onPressed: () => Scaffold.of(ctx).openDrawer(),
        ),
      ),
      actions: [
        if (onToggleSearch != null)
          IconButton(
            icon: Icon(isSearching ? Icons.close : Icons.search),
            tooltip: isSearching ? 'Tutup Pencarian' : 'Cari UID / Nama',
            onPressed: onToggleSearch,
          ),
        _buildSyncAction(),
        Builder(
          builder: (ctx) => IconButton(
            icon: const Icon(Icons.fact_check_outlined),
            tooltip: 'Panel Menu Attendance',
            onPressed: () => Scaffold.of(ctx).openEndDrawer(),
          ),
        ),
      ],
    );
  }

  Widget _buildSyncAction() {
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
        tooltip: 'Sinkronkan Daftar Absen',
        onPressed: onRefresh,
      );
    }

    final controller = syncController;
    if (controller == null) return buildButton(false);

    return ListenableBuilder(
      listenable: controller,
      builder: (_, _) => buildButton(controller.isSyncing),
    );
  }
}
