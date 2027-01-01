import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_core/shared_core.dart';
import 'package:shared_ui/shared_ui.dart';

import 'bottom_navbar.dart';
import 'button_navrail.dart';

/// Widget cangkang (shell) navigasi utama aplikasi Shop Sphere.
/// Membungkus `StatefulNavigationShell` dari GoRouter dengan `Scaffold`:
/// - Mode potret: `ShopBottomNavbar`
/// - Mode lanskap: `ButtonNavRail`
class AppNavigator extends StatefulWidget {
  /// Pengontrol status dan perpindahan cabang (branch) dari GoRouter.
  final StatefulNavigationShell navigationShell;

  const AppNavigator({super.key, required this.navigationShell});

  @override
  State<AppNavigator> createState() => _AppNavigatorState();
}

class _AppNavigatorState extends State<AppNavigator> {
  static const List<AppNavDestination> _destinations =
      ShopBottomNavBar.defaultDestinations;

  /// Fungsi yang dipanggil ketika salah satu item navigasi ditekan.
  /// - `index`: urutan tab yang dipilih (0 sampai jumlah branch - 1).
  /// - `initialLocation`: jika pengguna menekan tab yang sedang aktif,
  ///   halaman akan dikembalikan ke rute awal tab tersebut.
  void _onItemTapped(int index) {
    AppGlobalScaffold.closeDrawer();
    widget.navigationShell.goBranch(
      index,
      initialLocation: index == widget.navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    // Mengambil indeks cabang (tab) yang sedang aktif saat ini
    final int currentIndex = widget.navigationShell.currentIndex;
    final bool isLandscape = isLandscapeNavigation(context);

    return Scaffold(
      key: AppGlobalScaffold.scaffoldKey,
      // Memungkinkan konten body memanjang hingga ke belakang bottomNavigationBar
      // hanya pada mode potret.
      extendBody: !isLandscape,
      drawerEnableOpenDragGesture: false,
      endDrawerEnableOpenDragGesture: false,
      // Mode lanskap: NavigationRail di sisi kiri; mode potret: langsung konten.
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

      // Bilah navigasi bawah hanya tampil pada mode potret.
      bottomNavigationBar: isLandscape
          ? null
          : ShopBottomNavBar(
              navigationShell: widget.navigationShell,
              currentIndex: currentIndex,
              onTap: _onItemTapped,
            ),
    );
  }
}
