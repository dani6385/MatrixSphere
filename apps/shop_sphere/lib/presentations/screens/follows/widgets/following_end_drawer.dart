import 'package:flutter/material.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';

class FollowingEndDrawer extends StatelessWidget {
  const FollowingEndDrawer({
    super.key,
    required this.userName,
    required this.memberTier,
    required this.walletBalance,
    required this.coins,
    required this.pendingOrdersCount,
    required this.selectedCategory,
    required this.categories,
    required this.onSelectCategory,
    required this.onResetFilters,
  });

  final String userName;
  final String memberTier;
  final String walletBalance;
  final int coins;
  final int pendingOrdersCount;
  final String selectedCategory;
  final List<String> categories;
  final ValueChanged<String> onSelectCategory;
  final VoidCallback onResetFilters;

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
              16,
            ),
            color: colors.primaryContainer.withValues(alpha: 0.65),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  userName,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '$memberTier • $walletBalance • $coins Koin',
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 8, 16, 4),
                  child: Text(
                    'FILTER KATEGORI TOKO',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                  ),
                ),
                ...categories.map(
                  (category) => RadioListTile<String>(
                    dense: true,
                    value: category,
                    // ignore: deprecated_member_use
                    groupValue: selectedCategory,
                    title: Text(category),
                    // ignore: deprecated_member_use
                    onChanged: (value) {
                      if (value != null) onSelectCategory(value);
                    },
                  ),
                ),
                const Divider(),
                ListTile(
                  dense: true,
                  leading: const Icon(Icons.receipt_long_rounded),
                  title: const Text('Pesanan Saya'),
                  trailing: pendingOrdersCount > 0
                      ? Badge(label: Text('$pendingOrdersCount'))
                      : null,
                  onTap: () {
                    Navigator.of(context).pop();
                    AppNavigation.pushToOrders(context);
                  },
                ),
                ListTile(
                  dense: true,
                  leading: const Icon(Icons.account_balance_wallet_outlined),
                  title: const Text('Dompet & Koin'),
                  onTap: () {
                    Navigator.of(context).pop();
                    AppNavigation.pushToWallet(context);
                  },
                ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: OutlinedButton.icon(
                onPressed: onResetFilters,
                icon: const Icon(Icons.restart_alt_rounded),
                label: const Text('Reset Semua Filter'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
