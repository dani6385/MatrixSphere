import 'package:flutter/material.dart';

class MonitorAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;

  const MonitorAppBar({
    super.key,
    this.title = 'Monitor',
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      title: Text(title),
      leading: Builder(
        builder: (context) => IconButton(
          icon: const Icon(Icons.menu),
          tooltip: 'Menu Monitor',
          onPressed: () => Scaffold.of(context).openDrawer(),
        ),
      ),
      actions: [
        Builder(
          builder: (context) => IconButton(
            icon: const Icon(Icons.monitor_heart_outlined),
            tooltip: 'Panel Menu Monitor',
            onPressed: () => Scaffold.of(context).openEndDrawer(),
          ),
        ),
      ],
    );
  }
}
