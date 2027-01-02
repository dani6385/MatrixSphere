import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';
import 'package:matrix_sphere/navigations/app_routes.dart';
import 'package:shared_services/shared_services.dart';
import 'package:shared_ui/shared_ui.dart';

import 'bottom_navbar.dart';

/// Custom `NavigationRail` untuk mode lanskap Seller Sphere (padanan `SellerBottomNavBar`).
///
/// - Default kecil (`_isExtended = false`, ikon saja).
/// - Tombol aksi **Logout** (bukan tab `selectedIndex`) digabung rapi di bagian
///   paling bawah bersama tombol **Buka Menu / Sembunyikan** rail.
class ButtonNavRail extends StatefulWidget {
  final StatefulNavigationShell navigationShell;
  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<AppNavDestination>? destinations;
  final VoidCallback? onLogout;

  const ButtonNavRail({
    super.key,
    required this.navigationShell,
    required this.currentIndex,
    required this.onTap,
    this.destinations,
    this.onLogout,
  });

  @override
  State<ButtonNavRail> createState() => _ButtonNavRailState();
}

class _ButtonNavRailState extends State<ButtonNavRail> {
  bool _isExtended = false;

  void _handleLogout() {
    if (widget.onLogout != null) {
      widget.onLogout!();
      return;
    }

    LogoutCard.showConfirmation(
      context,
      onLogoutSuccess: () {
        matrixSessionAuth.signOutSession();
        if (mounted) {
          context.go(AppRoutes.loginOption);
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<AppNavDestination> resolvedDestinations =
        (widget.destinations != null && widget.destinations!.isNotEmpty)
        ? widget.destinations!
        : SellerBottomNavBar.defaultDestinations;

    // Merah gelap agar tetap kontras jelas di atas latar `kNeonCyan`.
    const Color logoutColor = Color(0xFFC62828);

    final Widget bottomActions = Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Divider(
              height: 1,
              color: kBrandBlack.withValues(alpha: 0.22),
            ),
          ),
          // Tombol Management User / Daftar Pekerja (aksi fullscreen)
          if (_isExtended)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              child: SizedBox(
                width: 184,
                child: TextButton.icon(
                  onPressed: () => AppNavigation.pushToProduct(context),
                  style: TextButton.styleFrom(
                    foregroundColor: kBrandBlack,
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    shape: const StadiumBorder(),
                  ),
                  icon: const Icon(Icons.groups_rounded, size: 22),
                  label: const Text(
                    'Daftar Pekerja',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            )
          else
            IconButton(
              tooltip: 'Daftar Pekerja',
              onPressed: () => AppNavigation.pushToProductDetail(context),
              icon: const Icon(
                Icons.groups_rounded,
                color: kBrandBlack,
                size: 22,
              ),
            ),

          const SizedBox(height: 2),
          // Tombol Management User / Daftar Pekerja (aksi fullscreen)
          if (_isExtended)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              child: SizedBox(
                width: 184,
                child: TextButton.icon(
                  onPressed: () => AppNavigation.pushToManagementUser(context),
                  style: TextButton.styleFrom(
                    foregroundColor: kBrandBlack,
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    shape: const StadiumBorder(),
                  ),
                  icon: const Icon(Icons.groups_rounded, size: 22),
                  label: const Text(
                    'Daftar Pekerja',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            )
          else
            IconButton(
              tooltip: 'Daftar Pekerja',
              onPressed: () => AppNavigation.pushToManagementUser(context),
              icon: const Icon(
                Icons.groups_rounded,
                color: kBrandBlack,
                size: 22,
              ),
            ),

          const SizedBox(height: 2),

          // Tombol Logout (aksi, bukan tab selectedIndex)
          if (_isExtended)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              child: SizedBox(
                width: 184,
                child: TextButton.icon(
                  onPressed: _handleLogout,
                  style: TextButton.styleFrom(
                    foregroundColor: logoutColor,
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    shape: const StadiumBorder(),
                  ),
                  icon: const Icon(Icons.logout_rounded, size: 22),
                  label: const Text(
                    'Logout',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            )
          else
            IconButton(
              tooltip: 'Logout',
              onPressed: _handleLogout,
              icon: const Icon(
                Icons.logout_rounded,
                color: logoutColor,
                size: 22,
              ),
            ),

          const SizedBox(height: 2),

          // Tombol Buka Menu / Sembunyikan rail
          if (_isExtended)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: SizedBox(
                width: 184,
                child: TextButton.icon(
                  onPressed: () => setState(() => _isExtended = false),
                  style: TextButton.styleFrom(
                    foregroundColor: kBrandBlack,
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    shape: const StadiumBorder(),
                  ),
                  icon: const Icon(Icons.chevron_left_rounded, size: 22),
                  label: const Text(
                    'Sembunyikan',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            )
          else
            IconButton(
              tooltip: 'Buka menu',
              onPressed: () => setState(() => _isExtended = true),
              icon: const Icon(
                Icons.chevron_right_rounded,
                color: kBrandBlack,
                size: 22,
              ),
            ),
        ],
      ),
    );

    return AppNavigationRail(
      destinations: resolvedDestinations,
      selectedIndex: widget.currentIndex,
      onDestinationSelected: widget.onTap,
      extended: _isExtended,
      showToggleButton: false,
      trailing: bottomActions,
    );
  }
}
