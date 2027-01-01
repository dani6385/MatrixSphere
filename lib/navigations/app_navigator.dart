import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_core/shared_core.dart';
import 'package:shared_ui/shared_ui.dart';
import 'bottom_navbar.dart';

/// Widget cangkang (shell) navigasi utama aplikasi Matrix Sphere.
/// Membungkus `StatefulNavigationShell` dari GoRouter dengan `Scaffold`:
/// - Mode potret: `BottomNavBar`
/// - Mode lanskap: `AppNavigationRail`
class AppNavigator extends StatefulWidget {
  /// Pengontrol status dan perpindahan cabang (branch) dari GoRouter.
  final StatefulNavigationShell navigationShell;

  /// Daftar item navigasi opsional agar tiap aplikasi (Admin Mikrotik,
  /// Client Connectivity, dll.) dapat menampilkan label/ikon sesuai
  /// `app_branches.dart` masing-masing pada mode potret maupun lanskap.
  final List<AppNavDestination>? destinations;

  const AppNavigator({
    super.key,
    required this.navigationShell,
    this.destinations,
  });

  @override
  State<AppNavigator> createState() => _AppNavigatorState();
}

class _AppNavigatorState extends State<AppNavigator> {
  static const List<AppNavDestination> _destinations = <AppNavDestination>[
    AppNavDestination(
      label: 'Home',
      icon: Icons.home_outlined,
      selectedIcon: Icons.home,
    ),
    AppNavDestination(
      label: 'Systems',
      icon: Icons.system_security_update_outlined,
      selectedIcon: Icons.system_security_update,
    ),
    AppNavDestination(
      label: 'Analytics',
      icon: Icons.analytics_outlined,
      selectedIcon: Icons.analytics,
    ),
    AppNavDestination(
      label: 'Transactions',
      icon: Icons.receipt_long_outlined,
      selectedIcon: Icons.receipt_long,
    ),
    AppNavDestination(
      label: 'Attendance',
      icon: Icons.access_time_outlined,
      selectedIcon: Icons.access_time,
    ),
  ];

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
    final List<AppNavDestination> resolvedDestinations =
        (widget.destinations != null && widget.destinations!.isNotEmpty)
            ? widget.destinations!
            : _destinations;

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
                AppNavigationRail(
                  destinations: resolvedDestinations,
                  selectedIndex: currentIndex,
                  onDestinationSelected: _onItemTapped,
                ),
                const VerticalDivider(width: 1, thickness: 1),
                Expanded(child: widget.navigationShell),
              ],
            )
          : widget.navigationShell,

      // Bilah navigasi bawah hanya tampil pada mode potret.
      bottomNavigationBar: isLandscape
          ? null
          : BottomNavBar(
              navigationShell: widget.navigationShell,
              currentIndex: currentIndex,
              onTap: _onItemTapped,
              destinations: widget.destinations,
            ),
    );
  }
}
