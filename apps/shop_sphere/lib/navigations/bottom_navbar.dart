import 'dart:ui';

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
  final bool frosted;
  final Color? color;

  const BottomNavBar({
    super.key,
    required this.navigationShell,
    required this.currentIndex,
    required this.onTap,
    this.frosted = true,
    this.color,
  });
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
    final Color selectedColor = colorScheme.primary;
    final Color selectedBackgroundColor = selectedColor.withValues(alpha: 0.14);
    final Color overlayColor = color ?? Colors.transparent;
    final double bottomInset = MediaQuery.viewPaddingOf(context).bottom;

    final List<GButton> tabs = [
      GButton(
        icon: Icons.home,
        text: 'Home',
        iconColor: unselectedColor,
        iconActiveColor: selectedColor,
        backgroundColor: selectedBackgroundColor,
      ),
      GButton(
        icon: Icons.system_security_update,
        text: 'Systems',
        iconColor: unselectedColor,
        iconActiveColor: selectedColor,
        backgroundColor: selectedBackgroundColor,
      ),
      GButton(
        icon: Icons.analytics,
        text: 'Analytics',
        iconColor: unselectedColor,
        iconActiveColor: selectedColor,
        backgroundColor: selectedBackgroundColor,
      ),
      GButton(
        icon: Icons.receipt_long,
        text: 'Transactions',
        iconColor: unselectedColor,
        iconActiveColor: selectedColor,
        backgroundColor: selectedBackgroundColor,
      ),
      GButton(
        icon: Icons.access_time,
        text: 'Attendance',
        iconColor: unselectedColor,
        iconActiveColor: selectedColor,
        backgroundColor: selectedBackgroundColor,
      ),
    ];

    final Widget navContent = Theme(
      data: Theme.of(context).copyWith(
        canvasColor: Colors.transparent,
        bottomAppBarTheme: const BottomAppBarThemeData(
          color: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
        ),
      ),
      child: Material(
        color: overlayColor,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        child: Padding(
          padding: EdgeInsets.only(bottom: bottomInset),
          child: CustomBottomNavBar(
            currentIndex: currentIndex,
            selectedIndex: currentIndex,
            onTap: onTap,
            tabs: tabs,
            items: const [],
            selectedIconColor: selectedIconColor,
            unselectedIconColor: selectedIconColor,
          ),
        ),
      ),
    );

    if (!frosted) {
      return navContent;
    }

    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: navContent,
      ),
    );
  }
}
