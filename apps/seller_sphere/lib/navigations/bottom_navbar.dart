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
  final List<AppNavDestination>? destinations;

  const SellerBottomNavBar({
    super.key,
    required this.navigationShell,
    required this.currentIndex,
    required this.onTap,
    this.destinations,
  });

  static const List<AppNavDestination> defaultDestinations =
      <AppNavDestination>[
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
