// matrixsphere/apps/shop_sphere/lib/peresentation/screens/home/widgets/Home_appbar.dart
import 'package:flutter/material.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';

class HomeAppBar extends StatelessWidget implements PreferredSizeWidget {
  final VoidCallback? onSearch;
  final VoidCallback? onNotification;

  const HomeAppBar({super.key, this.onSearch, this.onNotification});

  @override
  Widget build(BuildContext context) {
    return AppBar(
      title: const Text('Home'),
      leading: Builder(
        builder: (context) => IconButton(
          icon: const Icon(Icons.menu_rounded),
          tooltip: 'Menu',
          onPressed: () {
            Scaffold.of(context).openDrawer();
          },
        ),
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.search_rounded),
          tooltip: 'Cari',
          onPressed: onSearch ?? () => AppNavigation.pushToSearching(context),
        ),
        IconButton(
          icon: const Icon(Icons.notifications_outlined),
          tooltip: 'Notifikasi',
          onPressed:
              onNotification ??
              () => AppNavigation.pushToNotification(context),
        ),
        IconButton(
          icon: const Icon(Icons.chat_bubble_outline_rounded),
          tooltip: 'Chat',
          onPressed: () {
            AppNavigation.pushTochating(context);
          },
        ),
        Builder(
          builder: (context) => IconButton(
            icon: const Icon(Icons.menu_open_rounded),
            tooltip: 'Pengaturan & Profil',
            onPressed: () {
              Scaffold.of(context).openEndDrawer();
            },
          ),
        ),
      ],
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}
