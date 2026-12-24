import 'package:flutter/material.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';
import 'package:seller_sphere/presentations/screens/home/data/home_data.dart';

class HomeMainDrawer extends StatelessWidget {
  final String activeRoute;
  final ValueChanged<String> onSelectRoute;
  final VoidCallback? onOpenCompanyProfile;
  final VoidCallback? onLogout;
  final String? bannerImageUrl;
  final String? logoImageUrl;

  const HomeMainDrawer({
    super.key,
    required this.activeRoute,
    required this.onSelectRoute,
    this.onOpenCompanyProfile,
    this.onLogout,
    this.bannerImageUrl,
    this.logoImageUrl,
  });

  void _handleOpenCompanyProfile(BuildContext context) {
    Navigator.pop(context);
    if (onOpenCompanyProfile != null) {
      onOpenCompanyProfile!.call();
    } else {
      AppNavigation.pushToCompanyProfile(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Drawer(
      child: Column(
        children: [
          _buildSellerHeader(context, colorScheme),
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                _navTile(context, 'home', 'Beranda Toko', Icons.home_outlined),
                _navTile(
                  context,
                  'company-profile',
                  'Company Profile',
                  Icons.business_outlined,
                ),
                _navTile(
                  context,
                  'products',
                  'Katalog',
                  Icons.inventory_2_outlined,
                ),
                _navTile(
                  context,
                  'products',
                  'Stok Produk',
                  Icons.inventory_2_outlined,
                ),
                _navTile(
                  context,
                  'orders',
                  'Pesanan Masuk',
                  Icons.receipt_long_outlined,
                ),
                _navTile(
                  context,
                  'finance',
                  'Keuangan & Pencairan',
                  Icons.account_balance_wallet_outlined,
                ),
                _navTile(
                  context,
                  'promotions',
                  'Voucher & Flash Sale',
                  Icons.local_offer_outlined,
                ),
                const Divider(),
                _navTile(
                  context,
                  'settings',
                  'Pengaturan Toko',
                  Icons.settings_outlined,
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.logout_rounded, color: Colors.red),
            title: const Text(
              'Keluar Akun',
              style: TextStyle(color: Colors.red, fontWeight: FontWeight.w600),
            ),
            onTap: () {
              Navigator.pop(context);
              onLogout?.call();
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSellerHeader(BuildContext context, ColorScheme colorScheme) {
    final hasBanner = bannerImageUrl != null && bannerImageUrl!.trim().isNotEmpty;
    final hasLogo = logoImageUrl != null && logoImageUrl!.trim().isNotEmpty;

    return Material(
      color: colorScheme.primaryContainer,
      child: InkWell(
        onTap: () => _handleOpenCompanyProfile(context),
        child: SizedBox(
          height: 204,
          width: double.infinity,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (hasBanner)
                Image.network(
                  bannerImageUrl!,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => _fallbackBanner(colorScheme),
                )
              else
                _fallbackBanner(colorScheme),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.18),
                      Colors.black.withValues(alpha: 0.72),
                    ],
                  ),
                ),
              ),
              SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Container(
                            width: 60,
                            height: 60,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: colorScheme.surface,
                              border: Border.all(
                                color: Colors.white,
                                width: 2,
                              ),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: hasLogo
                                ? Image.network(
                                    logoImageUrl!,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) => Icon(
                                      Icons.storefront_rounded,
                                      size: 30,
                                      color: colorScheme.primary,
                                    ),
                                  )
                                : Icon(
                                    Icons.storefront_rounded,
                                    size: 30,
                                    color: colorScheme.primary,
                                  ),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.45),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.3),
                              ),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Company Profile',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                SizedBox(width: 4),
                                Icon(
                                  Icons.chevron_right_rounded,
                                  color: Colors.white,
                                  size: 16,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        HomeData.storeName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        '${HomeData.storeHandle} • ${HomeData.storeTier}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _fallbackBanner(ColorScheme colorScheme) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            colorScheme.primary,
            colorScheme.primaryContainer,
          ],
        ),
      ),
    );
  }

  Widget _navTile(
    BuildContext context,
    String routeKey,
    String title,
    IconData icon,
  ) {
    final selected = activeRoute == routeKey;
    return ListTile(
      selected: selected,
      leading: Icon(icon),
      title: Text(title),
      onTap: () {
        Navigator.pop(context);
        AppNavigation.pushToCatalog(context);
        AppNavigation.pushToStockProduct(context);
      },
    );
  }
}
