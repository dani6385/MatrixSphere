import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';

class FollowingDrawer extends StatelessWidget {
  const FollowingDrawer({
    super.key,
    required this.currentUid,
    this.sellerCompanyName,
    required this.liveCount,
    required this.onFilterLive,
    required this.onShowAll,
  });

  final String? currentUid;
  final String? sellerCompanyName;
  final int liveCount;
  final VoidCallback onFilterLive;
  final VoidCallback onShowAll;

  bool get _isSellerStaff =>
      currentUid != null &&
      currentUid!.isNotEmpty &&
      sellerCompanyName != null &&
      sellerCompanyName!.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Drawer(
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(
              16,
              MediaQuery.of(context).padding.top + 18,
              16,
              18,
            ),
            color: _isSellerStaff
                ? colors.secondaryContainer
                : colors.primaryContainer,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _isSellerStaff ? sellerCompanyName! : 'Matrix Sphere',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _isSellerStaff
                      ? 'Seller Staff Context • Shop Sphere'
                      : 'Official Ecosystem • Buyer Following',
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              children: [
                ListTile(
                  leading: const Icon(Icons.sensors_rounded, color: Colors.red),
                  title: const Text('Sedang Streaming'),
                  trailing: Badge(label: Text('$liveCount')),
                  onTap: onFilterLive,
                ),
                ListTile(
                  leading: const Icon(Icons.storefront_outlined),
                  title: const Text('Semua Toko Diikuti'),
                  onTap: onShowAll,
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.home_outlined),
                  title: const Text('Kembali ke Beranda'),
                  onTap: () {
                    Navigator.of(context).pop();
                    AppNavigation.goToHome(context);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.apartment_rounded),
                  title: Text(
                    _isSellerStaff
                        ? 'Profil Company Seller'
                        : 'Profil Matrix Sphere',
                  ),
                  onTap: () {
                    Navigator.of(context).pop();
                    final targetRoute = _isSellerStaff
                        ? AppNavigation.pushToCompanySeller(context)
                        : AppNavigation.pushToCompanyProfile(context);

                    // Jika AppNavigation.* berisi path ('/seller-company', '/company/matrix-sphere'):
                    context.push(targetRoute as String);
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
