// D:/matrixsphere/apps/admin_mikrotik/lib/screens/home/home_appbar.dart
import 'package:flutter/material.dart';
import 'package:admin_mikrotik/navigations/admin_role_guard.dart';

class HomeAppBar extends StatelessWidget implements PreferredSizeWidget {
  const HomeAppBar({
    super.key,
    required this.guardResult,
    required this.routerIdentity,
    required this.isRouterOnline,
    required this.isRefreshing,
    required this.onRefresh,
    required this.onOpenMainDrawer,
    required this.onOpenEndDrawer,
  });

  final AdminGuardDecisionResult guardResult;
  final String routerIdentity;
  final bool isRouterOnline;
  final bool isRefreshing;
  final VoidCallback onRefresh;
  final VoidCallback onOpenMainDrawer;
  final VoidCallback onOpenEndDrawer;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight + 10);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final shopLabel = guardResult.shopId ?? 'NO-SHOP';

    return AppBar(
      elevation: 0,
      leading: IconButton(
        tooltip: 'Menu Utama',
        icon: const Icon(Icons.menu_rounded),
        onPressed: onOpenMainDrawer,
      ),
      titleSpacing: 4,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.router_rounded,
                size: 16,
                color: isRouterOnline ? Colors.greenAccent : Colors.orangeAccent,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  routerIdentity.isEmpty ? 'Mikrotik Control' : routerIdentity,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Row(
            children: [
              _MiniBadge(
                label: shopLabel,
                color: Colors.blueGrey,
              ),
              const SizedBox(width: 6),
              _MiniBadge(
                label: guardResult.canUploadVoucherSales
                    ? 'Voucher Upload OK'
                    : 'No Voucher Upload',
                color: guardResult.canUploadVoucherSales
                    ? Colors.teal
                    : Colors.redAccent,
              ),
            ],
          ),
        ],
      ),
      actions: [
        IconButton(
          tooltip: 'Refresh Telemetry',
          onPressed: isRefreshing ? null : onRefresh,
          icon: isRefreshing
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.sync_rounded),
        ),
        IconButton(
          tooltip: 'Filter & Aksi Cepat',
          icon: const Icon(Icons.tune_rounded),
          onPressed: onOpenEndDrawer,
        ),
      ],
    );
  }
}

class _MiniBadge extends StatelessWidget {
  const _MiniBadge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}
