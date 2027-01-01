import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_nav_bar/google_nav_bar.dart';
import 'package:shared_ui/shared_ui.dart';

/// Custom Bottom Navigation Bar khusus aplikasi Client Connectivity.
///
/// Urutan tab harus selaras dengan `StatefulShellBranch` pada `app_branches.dart`:
/// 0: Home, 1: Member, 2: Top Up, 3: Controller, 4: Account.
class ClientBottomNavBar extends StatelessWidget {
  final StatefulNavigationShell navigationShell;
  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<AppNavDestination>? destinations;

  const ClientBottomNavBar({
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
          icon: Icons.home_outlined,
          selectedIcon: Icons.home_rounded,
        ),
        AppNavDestination(
          label: 'Member',
          icon: Icons.group_outlined,
          selectedIcon: Icons.group_rounded,
        ),
        AppNavDestination(
          label: 'Top Up',
          icon: Icons.account_balance_wallet_outlined,
          selectedIcon: Icons.account_balance_wallet_rounded,
        ),
        AppNavDestination(
          label: 'Controller',
          icon: Icons.router_outlined,
          selectedIcon: Icons.router_rounded,
        ),
        AppNavDestination(
          label: 'Account',
          icon: Icons.account_circle_outlined,
          selectedIcon: Icons.account_circle_rounded,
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
