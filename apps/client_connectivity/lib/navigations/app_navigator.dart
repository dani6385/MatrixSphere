import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_core/shared_core.dart';
import 'package:shared_ui/shared_ui.dart';

import 'bottom_navbar.dart';

/// Widget shell navigasi utama khusus aplikasi Seller Sphere.
/// Membungkus `StatefulNavigationShell` dari GoRouter dengan `Scaffold`:
/// - Mode potret: `SellerBottomNavBar`
/// - Mode lanskap: `AppNavigationRail`
class AppNavigator extends StatefulWidget {
  final StatefulNavigationShell navigationShell;

  const AppNavigator({super.key, required this.navigationShell});

  @override
  State<AppNavigator> createState() => _AppNavigatorState();
}

class _AppNavigatorState extends State<AppNavigator> {
  static const List<AppNavDestination> _destinations = <AppNavDestination>[
    AppNavDestination(
      label: 'Home',
      icon: Icons.storefront_outlined,
      selectedIcon: Icons.storefront_rounded,
    ),
    AppNavDestination(
      label: 'Live',
      icon: Icons.live_tv_outlined,
      selectedIcon: Icons.live_tv_rounded,
    ),
    AppNavDestination(
      label: 'Transaksi',
      icon: Icons.receipt_long_outlined,
      selectedIcon: Icons.receipt_long_rounded,
    ),
    AppNavDestination(
      label: 'Keuangan',
      icon: Icons.account_balance_wallet_outlined,
      selectedIcon: Icons.account_balance_wallet_rounded,
    ),
    AppNavDestination(
      label: 'Absensi',
      icon: Icons.access_time_outlined,
      selectedIcon: Icons.access_time_rounded,
    ),
  ];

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
    final bool isLandscape = isLandscapeNavigation(context);

    return Scaffold(
      key: AppGlobalScaffold.scaffoldKey,
      extendBody: !isLandscape,
      drawerEnableOpenDragGesture: false,
      endDrawerEnableOpenDragGesture: false,
      body: isLandscape
          ? Row(
              children: [
                AppNavigationRail(
                  destinations: _destinations,
                  selectedIndex: currentIndex,
                  onDestinationSelected: _onItemTapped,
                ),
                const VerticalDivider(width: 1, thickness: 1),
                Expanded(child: widget.navigationShell),
              ],
            )
          : widget.navigationShell,
      bottomNavigationBar: isLandscape
          ? null
          : SellerBottomNavBar(
              navigationShell: widget.navigationShell,
              currentIndex: currentIndex,
              onTap: _onItemTapped,
            ),
    );
  }
}
