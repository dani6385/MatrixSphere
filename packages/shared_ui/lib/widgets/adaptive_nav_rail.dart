import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Definisi satu item navigasi bersama untuk mode potret (`BottomNavBar`)
/// maupun mode lanskap (`NavigationRail`).
@immutable
class AppNavDestination {
  final String label;
  final IconData icon;
  final IconData selectedIcon;

  const AppNavDestination({
    required this.label,
    required this.icon,
    IconData? selectedIcon,
  }) : selectedIcon = selectedIcon ?? icon;

  NavigationRailDestination toRailDestination() {
    return NavigationRailDestination(
      icon: Icon(icon),
      selectedIcon: Icon(selectedIcon),
      label: Text(label),
    );
  }
}

/// Mengembalikan `true` ketika perangkat/jendela berada pada mode lanskap
/// sehingga navigasi beralih dari `BottomNavBar` ke `NavigationRail`.
bool isLandscapeNavigation(BuildContext context) {
  return MediaQuery.orientationOf(context) == Orientation.landscape;
}

/// `NavigationRail` seragam untuk seluruh aplikasi Matrix Sphere pada mode
/// lanskap, diselaraskan dengan tema `kBrandPrimary` dan aman pada layar pendek
/// (tidak overflow vertikal berkat `SingleChildScrollView`).
class AppNavigationRail extends StatelessWidget {
  final List<AppNavDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final bool? extended;
  final double extendedBreakpoint;
  final Widget? leading;
  final Widget? trailing;

  const AppNavigationRail({
    super.key,
    required this.destinations,
    required this.selectedIndex,
    required this.onDestinationSelected,
    this.extended,
    this.extendedBreakpoint = 1000,
    this.leading,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final bool isExtended =
        extended ?? MediaQuery.sizeOf(context).width >= extendedBreakpoint;

    return Material(
      color: colorScheme.surface,
      surfaceTintColor: Colors.transparent,
      child: SafeArea(
        right: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: IntrinsicHeight(
                  child: NavigationRail(
                    selectedIndex: selectedIndex,
                    onDestinationSelected: onDestinationSelected,
                    extended: isExtended,
                    labelType: isExtended
                        ? NavigationRailLabelType.none
                        : NavigationRailLabelType.all,
                    backgroundColor: Colors.transparent,
                    indicatorColor: kBrandPrimary.withValues(alpha: 0.14),
                    selectedIconTheme: const IconThemeData(
                      color: kBrandPrimary,
                    ),
                    unselectedIconTheme: IconThemeData(
                      color: colorScheme.onSurfaceVariant,
                    ),
                    selectedLabelTextStyle: theme.textTheme.labelMedium
                        ?.copyWith(
                          color: kBrandPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                    unselectedLabelTextStyle: theme.textTheme.labelMedium
                        ?.copyWith(color: colorScheme.onSurfaceVariant),
                    leading: leading,
                    trailing: trailing,
                    destinations: [
                      for (final item in destinations) item.toRailDestination(),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
