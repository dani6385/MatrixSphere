import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_nav_bar/google_nav_bar.dart';
import 'package:shared_ui/shared_ui.dart';

/// Custom Bottom Navigation Bar khusus aplikasi Seller Sphere.
///
/// Urutan tab harus selaras dengan `StatefulShellBranch` pada `app_branches.dart`:
/// 0: Home, 1: Live, 2: Transaksi, 3: Keuangan, 4: Absensi.
class SellerBottomNavBar extends StatelessWidget {
  final StatefulNavigationShell navigationShell;
  final int currentIndex;
  final ValueChanged<int> onTap;

  const SellerBottomNavBar({
    super.key,
    required this.navigationShell,
    required this.currentIndex,
    required this.onTap,
  });

  Color? get selectedIconColor => null;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final Color unselectedColor = colorScheme.onSurfaceVariant;
    final Color selectedColor = kBrandPrimary;
    final Color selectedBackgroundColor = kBrandPrimary.withValues(alpha: 0.14);

    final List<GButton> tabs = [
      GButton(
        icon: Icons.storefront_rounded,
        text: 'Home',
        iconColor: unselectedColor,
        iconActiveColor: selectedColor,
        backgroundColor: selectedBackgroundColor,
      ),
      GButton(
        icon: Icons.live_tv_rounded,
        text: 'Live',
        iconColor: unselectedColor,
        iconActiveColor: selectedColor,
        backgroundColor: selectedBackgroundColor,
      ),
      GButton(
        icon: Icons.receipt_long_rounded,
        text: 'Transaksi',
        iconColor: unselectedColor,
        iconActiveColor: selectedColor,
        backgroundColor: selectedBackgroundColor,
      ),
      GButton(
        icon: Icons.account_balance_wallet_rounded,
        text: 'Keuangan',
        iconColor: unselectedColor,
        iconActiveColor: selectedColor,
        backgroundColor: selectedBackgroundColor,
      ),
      GButton(
        icon: Icons.access_time_rounded,
        text: 'Absensi',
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
