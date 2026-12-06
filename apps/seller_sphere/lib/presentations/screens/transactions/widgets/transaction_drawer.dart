import 'package:flutter/material.dart';

class TransactionDrawer extends StatelessWidget {
  final String sellerId;
  final VoidCallback? onOpenSettings;
  final VoidCallback onOpenProductScreen;

  const TransactionDrawer({
    super.key,
    required this.sellerId,
    required this.onOpenSettings,
    required this.onOpenProductScreen,
  });

  void _closeAndRun(BuildContext context, VoidCallback action) {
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
    final safeSellerId = sellerId.trim().isEmpty ? '-' : sellerId.trim();

    return Drawer(
      child: SafeArea(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  const Icon(Icons.storefront, size: 32),
                  const SizedBox(height: 8),
                  const Text(
                    'Menu Seller',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    'ID: $safeSellerId',
                    style: const TextStyle(fontSize: 12),
                  ),
                ],
              ),
            ),
            ListTile(
              leading: const Icon(Icons.inventory_2_outlined),
              title: const Text('Kelola Produk'),
              onTap: () => _closeAndRun(context, onOpenProductScreen),
            ),
            if (onOpenSettings != null)
              ListTile(
                leading: const Icon(Icons.settings_outlined),
                title: const Text('Pengaturan Aplikasi'),
                onTap: () => _closeAndRun(context, onOpenSettings!),
              ),
          ],
        ),
      ),
    );
  }
}