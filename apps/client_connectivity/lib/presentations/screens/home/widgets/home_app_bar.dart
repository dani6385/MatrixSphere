import 'package:client_connectivity/presentations/screens/home/data/home_data.dart';
import 'package:flutter/material.dart';


class HomeAppBar extends StatelessWidget implements PreferredSizeWidget {
  const HomeAppBar({
    super.key,
    required this.title,
    required this.connectionState,
    this.subtitle,
    this.onRefreshTap,
    this.onEndDrawerTap,
  });

  final String title;
  final String? subtitle;
  final MikrotikConnectionState connectionState;
  final VoidCallback? onRefreshTap;
  final VoidCallback? onEndDrawerTap;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isConnected = connectionState == MikrotikConnectionState.connected;

    return AppBar(
      elevation: 0,
      scrolledUnderElevation: 2,
      leading: Builder(
        builder: (context) => IconButton(
          tooltip: 'Menu MikroTik',
          icon: const Icon(Icons.menu_rounded),
          onPressed: () => Scaffold.of(context).openDrawer(),
        ),
      ),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Flexible(
                child: Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 6),
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isConnected ? Colors.green : Colors.orange,
                ),
              ),
            ],
          ),
          if (subtitle != null && subtitle!.isNotEmpty)
            Text(
              subtitle!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              overflow: TextOverflow.ellipsis,
            ),
        ],
      ),
      actions: [
        IconButton(
          tooltip: 'Segarkan Koneksi',
          icon: const Icon(Icons.refresh_rounded),
          onPressed: onRefreshTap,
        ),
        Builder(
          builder: (context) => IconButton(
            tooltip: 'Profil Pengguna',
            icon: const Icon(Icons.account_circle_outlined),
            onPressed: onEndDrawerTap ?? () => Scaffold.of(context).openEndDrawer(),
          ),
        ),
        const SizedBox(width: 4),
      ],
    );
  }
}
