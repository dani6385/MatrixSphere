import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_nav_bar/google_nav_bar.dart';
import 'package:shared_ui/shared_ui.dart';

/// Custom Bottom Navigation Bar for the main application shell.
///
/// Menyediakan item navigasi utama dengan pemisahan warna yang jelas
/// antara tab yang sedang aktif (selected) dan tidak aktif (unselected).
class BottomNavBar extends StatelessWidget {
  final StatefulNavigationShell navigationShell;
  final int currentIndex;
  final Function(int) onTap;
  final List<AppNavDestination>? destinations;

  const BottomNavBar({
    super.key,
    required this.navigationShell,
    required this.currentIndex,
    required this.onTap,
    this.destinations,
  });

  /// Daftar tab default Matrix Sphere (selaras dengan `app_branches.dart`):
  /// 0: Home, 1: Systems, 2: Analytics, 3: Monitor, 4: Attendance.
  static const List<AppNavDestination> defaultDestinations =
      <AppNavDestination>[
        AppNavDestination(
          label: 'Home',
          icon: Icons.home_outlined,
          selectedIcon: Icons.home_rounded,
        ),
        AppNavDestination(
          label: 'Systems',
          icon: Icons.settings_suggest_outlined,
          selectedIcon: Icons.settings_suggest_rounded,
        ),
        AppNavDestination(
          label: 'Analytics',
          icon: Icons.analytics_outlined,
          selectedIcon: Icons.analytics_rounded,
        ),
        AppNavDestination(
          label: 'Monitor',
          icon: Icons.monitor_heart_outlined,
          selectedIcon: Icons.monitor_heart_rounded,
        ),
        AppNavDestination(
          label: 'Attendance',
          icon: Icons.access_time_outlined,
          selectedIcon: Icons.access_time_rounded,
        ),
      ];

  Color? get selectedIconColor => null;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final Color unselectedColor = colorScheme.onSurfaceVariant;
    final Color selectedColor = kBrandPrimary;
    final Color selectedBackgroundColor = kBrandPrimary.withValues(alpha: 0.14);
    final List<AppNavDestination> resolved =
        (destinations != null && destinations!.isNotEmpty)
            ? destinations!
            : defaultDestinations;

    final List<GButton> tabs = [
      for (final item in resolved)
        GButton(
          icon: item.selectedIcon,
          text: item.label,
          iconColor: unselectedColor,
          iconActiveColor: selectedColor,
          backgroundColor: selectedBackgroundColor,
        ),
    ];

    return CustomBottomNavBar(
      currentIndex: currentIndex,
      selectedIndex: currentIndex,
      onTap: onTap,
      tabs: tabs,
      items: const [],
      selectedIconColor: selectedIconColor,
      unselectedIconColor: selectedIconColor,
    );
  }
}
