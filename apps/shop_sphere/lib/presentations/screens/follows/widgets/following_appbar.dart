import 'package:flutter/material.dart';

class FollowingAppBar extends StatelessWidget implements PreferredSizeWidget {
  const FollowingAppBar({
    super.key,
    required this.totalCount,
    required this.liveCount,
    required this.liveOnly,
    required this.onQueryChanged,
    required this.onToggleLiveOnly,
    this.onOpenEndDrawer,
  });

  final int totalCount;
  final int liveCount;
  final bool liveOnly;
  final ValueChanged<String> onQueryChanged;
  final VoidCallback onToggleLiveOnly;
  final VoidCallback? onOpenEndDrawer;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight + 56);

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return AppBar(
      leading: IconButton(
        tooltip: 'Drawer Pengikut',
        icon: const Icon(Icons.menu_rounded),
        onPressed: () => Scaffold.of(context).openDrawer(),
      ),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Toko Diikuti'),
          Text(
            '$liveCount sedang streaming • $totalCount toko',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 4),
          child: FilterChip(
            selected: liveOnly,
            label: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.sensors_rounded,
                  size: 15,
                  color: liveOnly ? colors.onSecondaryContainer : colors.error,
                ),
                const SizedBox(width: 4),
                const Text('LIVE'),
              ],
            ),
            onSelected: (_) => onToggleLiveOnly(),
          ),
        ),
        IconButton(
          tooltip: 'Filter & Menu Akun',
          icon: const Icon(Icons.tune_rounded),
          onPressed:
              onOpenEndDrawer ?? () => Scaffold.of(context).openEndDrawer(),
        ),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(56),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
          child: TextField(
            onChanged: onQueryChanged,
            decoration: InputDecoration(
              isDense: true,
              hintText: 'Cari toko diikuti atau judul streaming...',
              prefixIcon: const Icon(Icons.search_rounded, size: 20),
              filled: true,
              fillColor: colors.surfaceContainerHighest.withValues(alpha: 0.7),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
