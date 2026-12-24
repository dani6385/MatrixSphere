import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
//import 'package:shared_ui/shared_ui.dart';
import 'bottom_navbar.dart';

/// Widget cangkang (shell) navigasi utama aplikasi Matrix Sphere.
/// Membungkus `StatefulNavigationShell` dari GoRouter dengan `Scaffold`
/// dan `BottomNavBar` agar bilah navigasi tetap tampil di semua tab utama.
class AppNavigator extends StatefulWidget {
  /// Pengontrol status dan perpindahan cabang (branch) dari GoRouter.
  final StatefulNavigationShell navigationShell;

  const AppNavigator({super.key, required this.navigationShell});

  @override
  State<AppNavigator> createState() => _AppNavigatorState();
}

class _AppNavigatorState extends State<AppNavigator> {
  void _onItemTapped(int index) {
    widget.navigationShell.goBranch(
      index,
      initialLocation: index == widget.navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final int currentIndex = widget.navigationShell.currentIndex;
    final double bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    final double navClearance = bottomInset + 88;
    final Color surfaceColor = Theme.of(context).colorScheme.surface;

    return Scaffold(
      extendBody: true,
      backgroundColor: surfaceColor,
      drawerEnableOpenDragGesture: false,
      endDrawerEnableOpenDragGesture: false,
      body: Padding(
        padding: EdgeInsets.only(bottom: navClearance),
        child: widget.navigationShell,
      ),
      bottomNavigationBar: BottomNavBar(
        navigationShell: widget.navigationShell,
        currentIndex: currentIndex,
        color: Colors.transparent,
        onTap: _onItemTapped,
        frosted: true,
      ),
    );
  }
}
