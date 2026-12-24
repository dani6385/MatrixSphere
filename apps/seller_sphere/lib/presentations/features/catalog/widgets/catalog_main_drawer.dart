import 'package:flutter/material.dart';
import 'package:seller_sphere/presentations/features/catalog/data/catalog_data.dart';

class CatalogMainDrawer extends StatelessWidget {
  final String activeRoute;
  final String? bannerUrl;
  final String? logoUrl;
  final ValueChanged<String> onSelectRoute;
  final VoidCallback? onOpenCompanyProfile;

  const CatalogMainDrawer({
    super.key,
    this.activeRoute = 'catalog',
    this.bannerUrl,
    this.logoUrl,
    required this.onSelectRoute,
    this.onOpenCompanyProfile,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final hasBanner = bannerUrl != null && bannerUrl!.trim().isNotEmpty;
    final hasLogo = logoUrl != null && logoUrl!.trim().isNotEmpty;

    return Drawer(
      child: Column(
        children: [
          Material(
            color: colorScheme.primaryContainer,
            child: InkWell(
              onTap: () {
                Navigator.pop(context);
                onOpenCompanyProfile?.call();
              },
              child: SizedBox(
                height: 180,
                width: double.infinity,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (hasBanner)
                      Image.network(
                        bannerUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const SizedBox.shrink(),
                      ),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.black.withValues(alpha: 0.15),
                            Colors.black.withValues(alpha: 0.72),
                          ],
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          CircleAvatar(
                            radius: 26,
                            backgroundColor: colorScheme.surface,
                            backgroundImage:
                                hasLogo ? NetworkImage(logoUrl!) : null,
                            child: hasLogo
                                ? null
                                : Icon(
                                    Icons.storefront_rounded,
                                    color: colorScheme.primary,
                                  ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            CatalogData.storeName,
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                          const Text(
                            '${CatalogData.storeHandle} • Company Profile',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                _tile(context, 'home', 'Beranda Toko', Icons.home_outlined),
                _tile(
                  context,
                  'catalog',
                  'Katalog Produk',
                  Icons.inventory_2_outlined,
                ),
                _tile(
                  context,
                  'orders',
                  'Pesanan Masuk',
                  Icons.receipt_long_outlined,
                ),
                _tile(
                  context,
                  'finance',
                  'Keuangan & Pencairan',
                  Icons.account_balance_wallet_outlined,
                ),
                _tile(
                  context,
                  'promotions',
                  'Promo & Diskon',
                  Icons.local_offer_outlined,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _tile(
    BuildContext context,
    String route,
    String title,
    IconData icon,
  ) {
    return ListTile(
      selected: activeRoute == route,
      leading: Icon(icon),
      title: Text(title),
      onTap: () {
        Navigator.pop(context);
        onSelectRoute(route);
      },
    );
  }
}
