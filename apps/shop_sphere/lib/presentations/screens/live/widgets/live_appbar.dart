import 'package:flutter/material.dart';

class LiveAppBar extends StatelessWidget implements PreferredSizeWidget {
  const LiveAppBar({
    super.key,
    required this.liveCount,
    required this.onRefresh,
    this.onOpenMainDrawer,
    this.onOpenEndDrawer,
  });

  final int liveCount;
  final VoidCallback onRefresh;
  final VoidCallback? onOpenMainDrawer;
  final VoidCallback? onOpenEndDrawer;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      leading: Builder(
        builder: (ctx) => IconButton(
          tooltip: 'Menu',
          icon: const Icon(Icons.menu_rounded),
          onPressed: onOpenMainDrawer ?? () => Scaffold.of(ctx).openDrawer(),
        ),
      ),
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Live Seller'),
          if (liveCount > 0) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.red.shade600,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '$liveCount LIVE',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ],
      ),
      actions: [
        IconButton(
          tooltip: 'Muat ulang',
          onPressed: onRefresh,
          icon: const Icon(Icons.refresh_rounded),
        ),
        Builder(
          builder: (ctx) => IconButton(
            tooltip: 'Filter & info siaran',
            icon: const Icon(Icons.tune_rounded),
            onPressed:
                onOpenEndDrawer ?? () => Scaffold.of(ctx).openEndDrawer(),
          ),
        ),
      ],
    );
  }
}
