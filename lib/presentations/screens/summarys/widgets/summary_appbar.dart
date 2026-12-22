import 'package:flutter/material.dart';

class SummaryAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;

  const SummaryAppBar({
    super.key,
    this.title = 'Ringkasan',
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
          tooltip: 'Menu Summary',
          onPressed: () => Scaffold.of(context).openDrawer(),
        ),
      ),
      actions: [
        Builder(
          builder: (context) => IconButton(
            icon: const Icon(Icons.filter_list),
            tooltip: 'Panel Menu Summary',
            onPressed: () => Scaffold.of(context).openEndDrawer(),
          ),
        ),
      ],
    );
  }
}
