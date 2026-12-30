import 'package:flutter/material.dart';

class ControllerAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final String routerTarget;
  final bool isOnline;
  final bool isBusy;
  final VoidCallback? onSync;
  final VoidCallback? onOpenEndDrawer;

  const ControllerAppBar({
    super.key,
    this.title = 'Controller Mikrotik',
    this.routerTarget = '192.168.88.1:8728',
    this.isOnline = true,
    this.isBusy = false,
    this.onSync,
    this.onOpenEndDrawer,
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
          tooltip: 'Menu Controller',
          onPressed: () => Scaffold.of(ctx).openDrawer(),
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
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: isOnline ? Colors.green : Colors.redAccent,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                '$routerTarget • ${isOnline ? 'Ready' : 'Offline'}',
                style: TextStyle(
                  fontSize: 11,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
      ),
      actions: [
        if (isBusy)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 12),
            child: Center(
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          )
        else
          IconButton(
            icon: const Icon(Icons.sync),
            tooltip: 'Sync State',
            onPressed: onSync,
          ),
        Builder(
          builder: (ctx) => IconButton(
            icon: const Icon(Icons.tune),
            tooltip: 'Controller Info',
            onPressed: onOpenEndDrawer ?? () => Scaffold.of(ctx).openEndDrawer(),
          ),
        ),
      ],
    );
  }
}
