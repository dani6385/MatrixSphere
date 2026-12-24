import 'package:flutter/material.dart';

class AttendanceHistoryAppBar extends StatelessWidget
    implements PreferredSizeWidget {
  final String title;
  final bool isSearching;
  final bool isSyncing;
  final TextEditingController? searchController;
  final ValueChanged<String>? onSearchChanged;
  final VoidCallback? onToggleSearch;
  final VoidCallback? onPickDateRange;
  final VoidCallback? onExportTap;
  final VoidCallback? onRefreshTap;

  const AttendanceHistoryAppBar({
    super.key,
    this.title = 'Riwayat Absensi',
    this.isSearching = false,
    this.isSyncing = false,
    this.searchController,
    this.onSearchChanged,
    this.onToggleSearch,
    this.onPickDateRange,
    this.onExportTap,
    this.onRefreshTap,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight + 2);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      elevation: 0,
      scrolledUnderElevation: 2,
      title: isSearching
          ? TextField(
              controller: searchController,
              autofocus: true,
              textInputAction: TextInputAction.search,
              decoration: const InputDecoration(
                hintText: 'Cari nama, ID, divisi, atau lokasi...',
                border: InputBorder.none,
              ),
              onChanged: onSearchChanged,
            )
          : Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
      actions: [
        if (onToggleSearch != null)
          IconButton(
            icon: Icon(isSearching ? Icons.close : Icons.search),
            tooltip: isSearching ? 'Tutup pencarian' : 'Cari riwayat',
            onPressed: onToggleSearch,
          ),
        if (!isSearching && onPickDateRange != null)
          IconButton(
            icon: const Icon(Icons.date_range_outlined),
            tooltip: 'Filter rentang tanggal',
            onPressed: onPickDateRange,
          ),
        if (!isSearching && (onExportTap != null || onRefreshTap != null))
          PopupMenuButton<String>(
            tooltip: 'Opsi lainnya',
            onSelected: (value) {
              if (value == 'refresh') onRefreshTap?.call();
              if (value == 'export') onExportTap?.call();
            },
            itemBuilder: (context) => [
              if (onRefreshTap != null)
                const PopupMenuItem(
                  value: 'refresh',
                  child: ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.sync),
                    title: Text('Sinkronkan ulang'),
                  ),
                ),
              if (onExportTap != null)
                const PopupMenuItem(
                  value: 'export',
                  child: ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.download_outlined),
                    title: Text('Ekspor rekap'),
                  ),
                ),
            ],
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
