import 'package:flutter/material.dart';
import 'package:seller_sphere/presentations/screens/home/data/home_data.dart';

class HomeAppBar extends StatelessWidget implements PreferredSizeWidget {
  final int unreadNotifications;
  final VoidCallback? onAddProduct;
  final VoidCallback? onToggleSearch;
  final bool isSearching;

  const HomeAppBar({
    super.key,
    required this.unreadNotifications,
    this.onAddProduct,
    this.onToggleSearch,
    this.isSearching = false,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return AppBar(
      elevation: 0,
      backgroundColor: colorScheme.surface,
      surfaceTintColor: colorScheme.surfaceTint,
      leading: Builder(
        builder: (context) => IconButton(
          tooltip: 'Menu Toko',
          icon: const Icon(Icons.menu_rounded),
          onPressed: () => Scaffold.of(context).openDrawer(),
        ),
      ),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            HomeData.storeName,
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            HomeData.storeTier,
            style: TextStyle(
              fontSize: 11,
              color: colorScheme.primary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
      actions: [
        IconButton(
          tooltip: isSearching ? 'Tutup Pencarian' : 'Cari Produk',
          icon: Icon(isSearching ? Icons.close_rounded : Icons.search_rounded),
          onPressed: onToggleSearch,
        ),
        IconButton(
          tooltip: 'Tambah Produk',
          icon: const Icon(Icons.add_box_outlined),
          onPressed: onAddProduct,
        ),
        Builder(
          builder: (context) => IconButton(
            tooltip: 'Notifikasi & Filter',
            icon: Badge(
              isLabelVisible: unreadNotifications > 0,
              label: Text('$unreadNotifications'),
              child: const Icon(Icons.notifications_none_rounded),
            ),
            onPressed: () => Scaffold.of(context).openEndDrawer(),
          ),
        ),
        const SizedBox(width: 4),
      ],
    );
  }
}
