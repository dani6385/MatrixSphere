import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_nav_bar/google_nav_bar.dart';
import 'package:shared_ui/shared_ui.dart';

 /*Custom Bottom Navigation Bar for the main application shell.

 Menyediakan item navigasi utama dengan pemisahan warna yang jelas
 antara tab yang sedang aktif (selected) dan tidak aktif (unselected),
 serta lapisan transparan/frosted di atas konten shell.*/
class BottomNavBar extends StatelessWidget {
  final StatefulNavigationShell navigationShell;
  final int currentIndex;
  final Function(int) onTap;
  final bool frosted;

  const BottomNavBar({
    super.key,
    required this.navigationShell,
    required this.currentIndex,
    required this.onTap,
    this.frosted = true,
  });

  Color? get selectedIconColor => null;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final double bottomInset = MediaQuery.viewPaddingOf(context).bottom;

    // 1. Konfigurasi warna tab yang TIDAK TERPILIH (unselected)
    final Color unselectedColor = colorScheme.onSurfaceVariant;
    // 2. Konfigurasi warna tab yang TERPILIH (selected)
    final Color selectedColor = colorScheme.primary;
    // 3. Warna latar belakang khusus untuk tab yang sedang aktif (selected)
    final Color selectedBackgroundColor = selectedColor.withValues(alpha: 0.14);

    // Daftar tab harus sesuai urutan StatefulShellBranch pada app_branches.dart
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

    final Widget navBar = CustomBottomNavBar(
      currentIndex: currentIndex,
      selectedIndex: currentIndex,
      onTap: onTap,
      tabs: tabs,
      items: const [],
      selectedIconColor: selectedIconColor,
      unselectedIconColor: selectedIconColor,
    );

    final Color overlayColor = frosted
        ? colorScheme.surface.withValues(alpha: 0.62)
        : Colors.transparent;

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(12, 0, 12, bottomInset == 0 ? 10 : 4),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: BackdropFilter(
            filter: frosted
                ? ui.ImageFilter.blur(sigmaX: 14, sigmaY: 14)
                : ui.ImageFilter.blur(sigmaX: 0, sigmaY: 0),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: overlayColor,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: colorScheme.outlineVariant.withValues(
                    alpha: frosted ? 0.35 : 0.18,
                  ),
                ),
              ),
              child: navBar,
            ),
          ),
        ),
      ),
    );
  }
}
