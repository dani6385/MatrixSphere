// matrixsphere/apps/seller_sphere/lib/peresentation/screens/transactions/widgets/transaction_main_drawer.dart
import 'package:flutter/material.dart';
import 'package:shared_services/shared_services.dart';

class TransactionMainDrawer extends StatelessWidget {
  final String sellerId;
  final String? sellerName;
  final VoidCallback? onOpenProduct;
  final VoidCallback? onOpenSettings;

  const TransactionMainDrawer({
    super.key,
    required this.sellerId,
    this.sellerName,
    this.onOpenProduct,
    this.onOpenSettings,
  });

  String? _readFirstString(Map<dynamic, dynamic> map, List<String> keys) {
    for (final key in keys) {
      final val = map[key];
      if (val is String && val.trim().isNotEmpty) {
        return val.trim();
      }
    }
    return null;
  }

  void _closeAndRun(BuildContext context, VoidCallback? action) {
    if (action == null) return;
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      action();
    });
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final bottomPadding = MediaQuery.of(context).padding.bottom + 20;
    final cleanSellerId = sellerId.trim();

    return Drawer(
      child: StreamBuilder(
        stream: rtdbService.stream('companies/$cleanSellerId'),
        builder: (context, companySnap) {
          final rawCompany = companySnap.data?.snapshot.value;
          final companyMap = rawCompany is Map
              ? rawCompany
              : const <dynamic, dynamic>{};

          return StreamBuilder(
            stream: rtdbService.stream('seller_sphere/shops/$cleanSellerId'),
            builder: (context, shopSnap) {
              final rawShop = shopSnap.data?.snapshot.value;
              final shopMap = rawShop is Map
                  ? rawShop
                  : const <dynamic, dynamic>{};

              final companyName =
                  _readFirstString(companyMap, [
                    'companyName',
                    'name',
                    'storeName',
                    'shopName',
                  ]) ??
                  _readFirstString(shopMap, [
                    'shopName',
                    'companyName',
                    'name',
                    'storeName',
                  ]) ??
                  (sellerName?.trim().isNotEmpty == true
                      ? sellerName!.trim()
                      : 'Seller Company');

              final bannerUrl =
                  _readFirstString(companyMap, [
                    'bannerUrl',
                    'banner_url',
                    'coverUrl',
                    'cover_url',
                    'banner',
                  ]) ??
                  _readFirstString(shopMap, [
                    'bannerUrl',
                    'banner_url',
                    'coverUrl',
                    'cover_url',
                    'banner',
                  ]);

              final logoUrl =
                  _readFirstString(companyMap, [
                    'logoUrl',
                    'logo_url',
                    'photoUrl',
                    'photo_url',
                    'avatarUrl',
                    'logo',
                  ]) ??
                  _readFirstString(shopMap, [
                    'logoUrl',
                    'logo_url',
                    'photoUrl',
                    'photo_url',
                    'avatarUrl',
                    'logo',
                  ]);

              return ListView(
                padding: EdgeInsets.fromLTRB(0, 0, 0, bottomPadding),
                children: [
                  SizedBox(
                    height: 190,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (bannerUrl != null)
                          Image.network(
                            bannerUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) =>
                                Container(color: colorScheme.primaryContainer),
                          )
                        else
                          Container(color: colorScheme.primary),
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
                        SafeArea(
                          bottom: false,
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    CircleAvatar(
                                      radius: 28,
                                      backgroundColor: colorScheme.surface,
                                      backgroundImage: logoUrl != null
                                          ? NetworkImage(logoUrl)
                                          : null,
                                      child: logoUrl == null
                                          ? Icon(
                                              Icons.storefront_rounded,
                                              size: 28,
                                              color: colorScheme.primary,
                                            )
                                          : null,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            companyName,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 17,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            'ID: ${cleanSellerId.isEmpty ? '-' : cleanSellerId}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: Colors.white70,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  ListTile(
                    leading: const Icon(Icons.inventory_2_outlined),
                    title: const Text('Product'),
                    onTap: () => _closeAndRun(context, onOpenProduct),
                  ),
                  if (onOpenSettings != null) ...[
                    const Divider(),
                    ListTile(
                      leading: const Icon(Icons.settings_outlined),
                      title: const Text('Pengaturan'),
                      onTap: () => _closeAndRun(context, onOpenSettings),
                    ),
                  ],
                ],
              );
            },
          );
        },
      ),
    );
  }
}
