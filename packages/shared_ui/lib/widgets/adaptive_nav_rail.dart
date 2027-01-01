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
      icon: Tooltip(
        message: label,
        child: Icon(icon, size: 22),
      ),
      selectedIcon: Tooltip(
        message: label,
        child: Icon(selectedIcon, size: 22),
      ),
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
/// lanskap.
///
/// Warna diselaraskan dengan [CustomBottomNavBar]:
/// - Latar rail: [kNeonCyan]
/// - Indikator aktif: [kBrandWhite]
/// - Ikon / label aktif: [kBrandPrimary]
/// - Ikon / label tidak aktif: [kBrandBlack] (kontras tinggi di atas cyan)
///
/// Mendukung tombol ciutkan/lebarkan (`showToggleButton`) serta ukuran
/// `minWidth` dan `minExtendedWidth` yang bisa disesuaikan.
class AppNavigationRail extends StatefulWidget {
  final List<AppNavDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;

  /// Paksa status extended (`true`/`false`). Jika `null`, mengikuti tombol
  /// toggle atau `extendedBreakpoint`.
  final bool? extended;

  /// Lebar layar minimum agar rail otomatis terbuka saat pertama tampil.
  final double extendedBreakpoint;

  /// Lebar rail saat mode kecil/ciut.
  final double minWidth;

  /// Lebar rail saat mode besar/extended.
  final double minExtendedWidth;

  /// Warna latar rail (default: [kNeonCyan] seperti `CustomBottomNavBar`).
  final Color? backgroundColor;

  /// Warna indikator item aktif (default: [kBrandWhite]).
  final Color? indicatorColor;

  /// Warna ikon & label item aktif (default: [kBrandPrimary]).
  final Color? selectedColor;

  /// Warna ikon & label item tidak aktif (default: [kBrandBlack]).
  final Color? unselectedColor;

  /// Tampilkan tombol ciutkan/lebarkan di bagian atas rail.
  final bool showToggleButton;

  final Widget? leading;
  final Widget? trailing;

  const AppNavigationRail({
    super.key,
    required this.destinations,
    required this.selectedIndex,
    required this.onDestinationSelected,
    this.extended,
    this.extendedBreakpoint = 1000,
    this.minWidth = 64.0,
    this.minExtendedWidth = 200.0,
    this.backgroundColor,
    this.indicatorColor,
    this.selectedColor,
    this.unselectedColor,
    this.showToggleButton = true,
    this.leading,
    this.trailing,
  });

  @override
  State<AppNavigationRail> createState() => _AppNavigationRailState();
}

class _AppNavigationRailState extends State<AppNavigationRail> {
  /// Default selalu kecil (ciut) agar hanya ikon yang tampil.
  bool _manualExtended = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bool isExtended = widget.extended ?? _manualExtended;

    final Color bgColor = widget.backgroundColor ?? kNeonCyan;
    final Color activeIndicator = widget.indicatorColor ?? kBrandWhite;
    final Color activeColor = widget.selectedColor ?? kBrandPrimary;
    final Color inactiveColor = widget.unselectedColor ?? kBrandBlack;

    final Widget? resolvedTrailing = widget.trailing ??
        (widget.showToggleButton && widget.extended == null
            ? Padding(
                padding: EdgeInsets.only(
                  bottom: 12,
                  right: isExtended ? 12 : 0,
                ),
                child: Align(
                  alignment: isExtended
                      ? Alignment.centerRight
                      : Alignment.center,
                  child: IconButton(
                    tooltip: isExtended ? 'Perkecil menu' : 'Perbesar menu',
                    onPressed: () {
                      setState(() => _manualExtended = !isExtended);
                    },
                    icon: Icon(
                      isExtended
                          ? Icons.chevron_left_rounded
                          : Icons.chevron_right_rounded,
                      color: inactiveColor,
                    ),
                  ),
                ),
              )
            : null);

    return Material(
      color: bgColor,
      surfaceTintColor: Colors.transparent,
      child: SafeArea(
        right: false,
        child: NavigationRail(
          selectedIndex: widget.selectedIndex,
          onDestinationSelected: widget.onDestinationSelected,
          extended: isExtended,
          scrollable: true,
          trailingAtBottom: true,
          minWidth: widget.minWidth,
          minExtendedWidth: widget.minExtendedWidth,
          // `none` menyembunyikan nama saat kecil (ikon saja),
          // dan tetap menampilkan nama di samping ikon saat `extended: true`.
          labelType: NavigationRailLabelType.none,
          backgroundColor: Colors.transparent,
          indicatorColor: activeIndicator,
          indicatorShape: isExtended
              ? const StadiumBorder()
              : const CircleBorder(),
          selectedIconTheme: IconThemeData(color: activeColor, size: 22),
          unselectedIconTheme: IconThemeData(color: inactiveColor, size: 22),
          selectedLabelTextStyle: theme.textTheme.labelMedium?.copyWith(
            color: activeColor,
            fontWeight: FontWeight.w700,
          ),
          unselectedLabelTextStyle: theme.textTheme.labelMedium?.copyWith(
            color: inactiveColor,
            fontWeight: FontWeight.w500,
          ),
          leading: widget.leading,
          trailing: resolvedTrailing,
          destinations: [
            for (final item in widget.destinations) item.toRailDestination(),
          ],
        ),
      ),
    );
  }
}
