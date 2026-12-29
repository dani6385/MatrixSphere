import 'package:flutter/material.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';
import 'package:seller_sphere/presentations/screens/transaction/data/transaction_data.dart';


class TransactionMainDrawer extends StatelessWidget {
  final TransactionCompanyDrawer company;
  final TransactionType? activeFilter;
  final ValueChanged<TransactionType?>? onSelectFilter;
  final VoidCallback? onNavigateHome;
  final VoidCallback? onNavigateProduct;
  final VoidCallback? onNavigateFinancial;
  final VoidCallback? onNavigateManagement;
  final VoidCallback? onNavigateStreaming;
  final VoidCallback? onNavigateNotifications;
  final VoidCallback? onNavigateSettings;

  const TransactionMainDrawer({
    super.key,
    required this.company,
    this.activeFilter,
    this.onSelectFilter,
    this.onNavigateHome,
    this.onNavigateProduct,
    this.onNavigateFinancial,
    this.onNavigateManagement,
    this.onNavigateStreaming,
    this.onNavigateNotifications,
    this.onNavigateSettings,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Drawer(
      child: Column(
        children: [
          // Banner + Foto/Logo Perusahaan
          SizedBox(
            height: 196,
            width: double.infinity,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.network(
                  company.bannerUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [scheme.primary, scheme.primaryContainer],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                  ),
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.black.withValues(alpha: 0.25),
                        Colors.black.withValues(alpha: 0.8),
                      ],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                  ),
                ),
                SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.88),
                              width: 2,
                            ),
                            color: scheme.surface,
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Image.network(
                            company.photoUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => Icon(
                              Icons.receipt_long,
                              color: scheme.primary,
                              size: 28,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                company.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                company.subtitle,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.85),
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              children: [
                if (onSelectFilter != null) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                    child: Text(
                      'FILTER TRANSAKSI',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                          ),
                    ),
                  ),
                  ListTile(
                    dense: true,
                    selected: activeFilter == null,
                    leading: const Icon(Icons.all_inbox_outlined),
                    title: const Text('Semua Transaksi'),
                    onTap: () {
                      Navigator.pop(context);
                      onSelectFilter!(null);
                    },
                  ),
                  ListTile(
                    dense: true,
                    selected: activeFilter == TransactionType.income,
                    leading: const Icon(
                      Icons.south_west,
                      color: Color(0xFF16A34A),
                    ),
                    title: const Text('Pemasukan'),
                    onTap: () {
                      Navigator.pop(context);
                      onSelectFilter!(TransactionType.income);
                    },
                  ),
                  ListTile(
                    dense: true,
                    selected: activeFilter == TransactionType.expense,
                    leading: const Icon(
                      Icons.north_east,
                      color: Color(0xFFDC2626),
                    ),
                    title: const Text('Pengeluaran'),
                    onTap: () {
                      Navigator.pop(context);
                      onSelectFilter!(TransactionType.expense);
                    },
                  ),
                  const Divider(height: 18),
                ],
                if (onNavigateHome != null)
                  ListTile(
                    leading: const Icon(Icons.home_outlined),
                    title: const Text('Beranda'),
                    onTap: () {
                      Navigator.pop(context);
                      onNavigateHome!();
                    },
                  ),
                ListTile(
                  leading: const Icon(Icons.inventory_2_outlined),
                  title: const Text('Produk Toko'),
                  subtitle: const Text('Katalog & stok produk seller'),
                  onTap: () {
                    if (onNavigateProduct != null) {
                      Navigator.pop(context);
                      onNavigateProduct!();
                    } else {
                      AppNavigation.pushToProduct(context);
                    }
                  },
                ),
                if (onNavigateFinancial != null)
                  ListTile(
                    leading: const Icon(Icons.account_balance_wallet_outlined),
                    title: const Text('Keuangan & Grafik'),
                    onTap: () {
                      Navigator.pop(context);
                      onNavigateFinancial!();
                    },
                  ),
                if (onNavigateManagement != null)
                  ListTile(
                    leading: const Icon(Icons.groups_outlined),
                    title: const Text('Manajemen Pekerja'),
                    onTap: () {
                      Navigator.pop(context);
                      onNavigateManagement!();
                    },
                  ),
                if (onNavigateStreaming != null)
                  ListTile(
                    leading: const Icon(Icons.videocam_outlined),
                    title: const Text('Live Streaming'),
                    onTap: () {
                      Navigator.pop(context);
                      onNavigateStreaming!();
                    },
                  ),
                if (onNavigateNotifications != null)
                  ListTile(
                    leading: const Icon(Icons.notifications_outlined),
                    title: const Text('Notifikasi'),
                    onTap: () {
                      Navigator.pop(context);
                      onNavigateNotifications!();
                    },
                  ),
              ],
            ),
          ),

          if (onNavigateSettings != null) ...[
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.settings_outlined),
              title: const Text('Pengaturan'),
              onTap: () {
                Navigator.pop(context);
                onNavigateSettings!();
              },
            ),
          ],
        ],
      ),
    );
  }
}
