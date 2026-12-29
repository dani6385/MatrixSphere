import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix_sphere/navigations/global_scafold.dart';

import 'bottom_navbar.dart';

/// Widget shell navigasi utama khusus aplikasi Seller Sphere.
/// Membungkus `StatefulNavigationShell` dari GoRouter dengan `Scaffold`
/// dan `SellerBottomNavBar` tanpa memengaruhi ikon aplikasi lain di monorepo.
class AppNavigator extends StatefulWidget {
  final StatefulNavigationShell navigationShell;

  const AppNavigator({super.key, required this.navigationShell});

  @override
  State<AppNavigator> createState() => _AppNavigatorState();
}

class _AppNavigatorState extends State<AppNavigator> {
  void _onItemTapped(int index) {
    AppGlobalScaffold.closeDrawer();
    widget.navigationShell.goBranch(
      index,
      initialLocation: index == widget.navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final int currentIndex = widget.navigationShell.currentIndex;

    return Scaffold(
      key: AppGlobalScaffold.scaffoldKey,
      extendBody: true,
      drawerEnableOpenDragGesture: false,
      endDrawerEnableOpenDragGesture: false,
      body: widget.navigationShell,
      bottomNavigationBar: SellerBottomNavBar(
        navigationShell: widget.navigationShell,
        currentIndex: currentIndex,
        onTap: _onItemTapped,
      ),
    );
  }
}
