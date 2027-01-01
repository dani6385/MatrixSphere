import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_core/shared_core.dart';
import 'package:shared_ui/shared_ui.dart';

import 'bottom_navbar.dart';
import 'button_navrail.dart';

/// Widget shell navigasi utama khusus aplikasi Client Connectivity.
/// Membungkus `StatefulNavigationShell` dari GoRouter dengan `Scaffold`:
/// - Mode potret: `ClientBottomNavBar`
/// - Mode lanskap: `ButtonNavRail`
class AppNavigator extends StatefulWidget {
  final StatefulNavigationShell navigationShell;

  const AppNavigator({super.key, required this.navigationShell});

  @override
  State<AppNavigator> createState() => _AppNavigatorState();
}

class _AppNavigatorState extends State<AppNavigator> {
  static const List<AppNavDestination> _destinations =
      ClientBottomNavBar.defaultDestinations;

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
                ButtonNavRail(
                  navigationShell: widget.navigationShell,
                  currentIndex: currentIndex,
                  onTap: _onItemTapped,
                  destinations: _destinations,
                ),
                const VerticalDivider(width: 1, thickness: 1),
                Expanded(child: widget.navigationShell),
              ],
            )
          : widget.navigationShell,
      bottomNavigationBar: isLandscape
          ? null
          : ClientBottomNavBar(
              navigationShell: widget.navigationShell,
              currentIndex: currentIndex,
              onTap: _onItemTapped,
              destinations: _destinations,
            ),
    );
  }
}
