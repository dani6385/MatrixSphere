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
/// - Tombol aksi (**Produk**, **Daftar Pekerja**, **Logger**, **Logout**)
///   digabung rapi di bagian paling bawah bersama tombol **Buka Menu / Sembunyikan**.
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
  // Merah gelap agar tetap kontras jelas di atas latar `kNeonCyan`.
  static const Color _logoutColor = Color(0xFFC62828);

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

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
    String? tooltip,
    Color color = kBrandBlack,
    FontWeight fontWeight = FontWeight.w600,
  }) {
    if (_isExtended) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        child: SizedBox(
          width: 184,
          child: TextButton.icon(
            onPressed: onPressed,
            style: TextButton.styleFrom(
              foregroundColor: color,
              alignment: Alignment.centerLeft,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              shape: const StadiumBorder(),
            ),
            icon: Icon(icon, size: 22),
            label: Text(label, style: TextStyle(fontWeight: fontWeight)),
          ),
        ),
      );
    }

    return IconButton(
      tooltip: tooltip ?? label,
      onPressed: onPressed,
      icon: Icon(icon, color: color, size: 22),
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<AppNavDestination> resolvedDestinations =
        (widget.destinations != null && widget.destinations!.isNotEmpty)
        ? widget.destinations!
        : SellerBottomNavBar.defaultDestinations;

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
          _buildActionButton(
            icon: Icons.inventory_2_rounded,
            label: 'Produk',
            onPressed: () => AppNavigation.pushToProduct(context),
          ),
          const SizedBox(height: 2),
          _buildActionButton(
            icon: Icons.groups_rounded,
            label: 'Daftar Pekerja',
            onPressed: () => AppNavigation.pushToManagementUser(context),
          ),
          const SizedBox(height: 2),
          _buildActionButton(
            icon: Icons.receipt_long_rounded,
            label: 'Logger',
            onPressed: () => AppNavigation.pushToLogger(context),
          ),
          const SizedBox(height: 2),
          _buildActionButton(
            icon: Icons.logout_rounded,
            label: 'Logout',
            color: _logoutColor,
            fontWeight: FontWeight.w700,
            onPressed: _handleLogout,
          ),
          const SizedBox(height: 2),
          _buildActionButton(
            icon: _isExtended
                ? Icons.chevron_left_rounded
                : Icons.chevron_right_rounded,
            label: 'Sembunyikan',
            tooltip: _isExtended ? 'Sembunyikan' : 'Buka menu',
            onPressed: () => setState(() => _isExtended = !_isExtended),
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
