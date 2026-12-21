// D:/matrixsphere/apps/client_connectivity/lib/features/home/widgets/home_appbar.dart
import 'package:flutter/material.dart';

class HomeAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String hotspotName;
  final String routerIdentity;
  final bool isConnected;
  final VoidCallback? onRefresh;

  const HomeAppBar({
    super.key,
    this.hotspotName = 'MT-RumahOnline-5G',
    this.routerIdentity = 'MikroTik RB750Gr3',
    this.isConnected = true,
    this.onRefresh,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return AppBar(
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isConnected ? Icons.wifi_tethering : Icons.wifi_off,
                size: 16,
                color: isConnected ? Colors.greenAccent : colorScheme.error,
              ),
              const SizedBox(width: 6),
              Text(
                hotspotName,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          Text(
            '$routerIdentity • ${isConnected ? "Terhubung" : "Terputus"}',
            style: TextStyle(
              fontSize: 11,
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
      actions: [
        IconButton(
          tooltip: 'Sinkronkan sesi MikroTik',
          onPressed: onRefresh,
          icon: const Icon(Icons.sync),
        ),
        Builder(
          builder: (context) => IconButton(
            tooltip: 'Info Sesi & Admin',
            onPressed: () => Scaffold.of(context).openEndDrawer(),
            icon: const Icon(Icons.tune),
          ),
        ),
      ],
    );
  }
}
