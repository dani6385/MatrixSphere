import 'package:flutter/material.dart';

class NotificationAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final int unreadCount;
  final bool isSelectionMode;
  final int selectedCount;
  final bool isSyncing;
  final VoidCallback? onMarkAllRead;
  final VoidCallback? onClearAll;
  final VoidCallback? onCancelSelection;
  final VoidCallback? onMarkSelectedRead;
  final VoidCallback? onDeleteSelected;
  final VoidCallback? onRefresh;

  const NotificationAppBar({
    super.key,
    this.title = 'Notifikasi',
    this.unreadCount = 0,
    this.isSelectionMode = false,
    this.selectedCount = 0,
    this.isSyncing = false,
    this.onMarkAllRead,
    this.onClearAll,
    this.onCancelSelection,
    this.onMarkSelectedRead,
    this.onDeleteSelected,
    this.onRefresh,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight + 2);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return AppBar(
      elevation: 0,
      scrolledUnderElevation: 2,
      backgroundColor: isSelectionMode ? scheme.secondaryContainer : scheme.surface,
      foregroundColor:
          isSelectionMode ? scheme.onSecondaryContainer : scheme.onSurface,
      leading: isSelectionMode
          ? IconButton(
              icon: const Icon(Icons.close),
              tooltip: 'Batalkan pilihan',
              onPressed: onCancelSelection,
            )
          : null,
      title: isSelectionMode
          ? Text(
              '$selectedCount dipilih',
              style: const TextStyle(fontWeight: FontWeight.w700),
            )
          : Row(
              children: [
                Flexible(
                  child: Text(
                    title,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                if (unreadCount > 0) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.primary,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      unreadCount > 99 ? '99+' : '$unreadCount',
                      style: TextStyle(
                        color: scheme.onPrimary,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ],
            ),
      actions: isSelectionMode
          ? [
              if (onMarkSelectedRead != null)
                IconButton(
                  icon: const Icon(Icons.mark_email_read_outlined),
                  tooltip: 'Tandai sudah dibaca',
                  onPressed: onMarkSelectedRead,
                ),
              if (onDeleteSelected != null)
                IconButton(
                  icon: Icon(Icons.delete_outline, color: scheme.error),
                  tooltip: 'Hapus terpilih',
                  onPressed: onDeleteSelected,
                ),
            ]
          : [
              if (onRefresh != null)
                IconButton(
                  icon: const Icon(Icons.sync),
                  tooltip: 'Sinkronkan',
                  onPressed: isSyncing ? null : onRefresh,
                ),
              PopupMenuButton<String>(
                tooltip: 'Opsi Notifikasi',
                onSelected: (value) {
                  switch (value) {
                    case 'mark_all_read':
                      onMarkAllRead?.call();
                    case 'clear_all':
                      onClearAll?.call();
                  }
                },
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: 'mark_all_read',
                    enabled: unreadCount > 0 && onMarkAllRead != null,
                    child: const ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.done_all),
                      title: Text('Tandai semua dibaca'),
                    ),
                  ),
                  PopupMenuItem(
                    value: 'clear_all',
                    enabled: onClearAll != null,
                    child: ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.delete_sweep_outlined, color: scheme.error),
                      title: Text(
                        'Bersihkan semua',
                        style: TextStyle(color: scheme.error),
                      ),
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
