// lib/presentations/screens/home/home_screen.dart
import 'package:flutter/material.dart';
import 'package:matrix_sphere/presentations/features/company/company_profile.dart';
import 'package:shared_services/firebase/rtdb_service.dart';
import 'package:seller_sphere/navigations/app_extractor.dart';

class HomeScreen extends StatefulWidget {
  final String sellerId;
  final String? sellerName;
  final VoidCallback? onOpenSettings;
  final VoidCallback? onLogout;

  const HomeScreen({
    super.key,
    required this.sellerId,
    this.sellerName,
    this.onOpenSettings,
    this.onLogout,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final RtdbService _rtdbService = RtdbService();
  int _currentIndex = 0;

  void _selectTab(int index) {
    if (index < 0 || index > 3) return;
    setState(() => _currentIndex = index);
  }

  String _formatCurrency(int amount) {
    final str = amount.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) buffer.write('.');
      buffer.write(str[i]);
    }
    return buffer.toString();
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      _HomeDashboardTab(
        sellerId: widget.sellerId,
        sellerName: widget.sellerName,
        rtdbService: _rtdbService,
        formatCurrency: _formatCurrency,
        onNavigateTab: _selectTab,
      ),
      ProductScreen(sellerId: widget.sellerId),
      TransactionScreen(
        sellerId: widget.sellerId,
        onOpenSettings: widget.onOpenSettings,
      ),
      const CompanyProfile(),
    ];

    const titles = [
      'Seller Sphere',
      'Kelola Produk',
      'Transaksi & Order',
      'Profil Perusahaan',
    ];

    return Scaffold(
      appBar: AppBar(title: Text(titles[_currentIndex])),
      drawer: _CompanyDrawer(
        sellerId: widget.sellerId,
        sellerName: widget.sellerName,
        rtdbService: _rtdbService,
        currentIndex: _currentIndex,
        onSelectTab: _selectTab,
        onOpenSettings: widget.onOpenSettings,
        onLogout: widget.onLogout,
      ),
      body: SafeArea(
        child: IndexedStack(index: _currentIndex, children: pages),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        type: BottomNavigationBarType.fixed,
        onTap: _selectTab,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.inventory_2_outlined),
            activeIcon: Icon(Icons.inventory_2),
            label: 'Produk',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.point_of_sale),
            activeIcon: Icon(Icons.point_of_sale),
            label: 'Transaksi',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.business_outlined),
            activeIcon: Icon(Icons.business),
            label: 'Company',
          ),
        ],
      ),
    );
  }
}

class _CompanyDrawer extends StatelessWidget {
  final String sellerId;
  final String? sellerName;
  final RtdbService rtdbService;
  final int currentIndex;
  final ValueChanged<int> onSelectTab;
  final VoidCallback? onOpenSettings;
  final VoidCallback? onLogout;

  const _CompanyDrawer({
    required this.sellerId,
    required this.sellerName,
    required this.rtdbService,
    required this.currentIndex,
    required this.onSelectTab,
    this.onOpenSettings,
    this.onLogout,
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

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).padding.bottom + 24;
    final colorScheme = Theme.of(context).colorScheme;

    return Drawer(
      child: StreamBuilder(
        stream: rtdbService.stream('companies/$sellerId'),
        builder: (context, snapshot) {
          final raw = snapshot.data?.snapshot.value;
          final companyMap = raw is Map ? raw : const <dynamic, dynamic>{};

          final companyName = _readFirstString(
                companyMap,
                ['companyName', 'name', 'storeName'],
              ) ??
              (sellerName?.trim().isNotEmpty == true
                  ? sellerName!.trim()
                  : 'Seller Sphere');

          final bannerUrl = _readFirstString(
            companyMap,
            ['bannerUrl', 'banner_url', 'coverUrl', 'cover_url', 'banner'],
          );

          final photoUrl = _readFirstString(
            companyMap,
            ['logoUrl', 'logo_url', 'photoUrl', 'photo_url', 'avatarUrl', 'logo'],
          );

          return ListView(
            padding: EdgeInsets.fromLTRB(0, 0, 0, bottomPadding),
            children: [
              SizedBox(
                height: 190,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // Banner Company
                    if (bannerUrl != null)
                      Image.network(
                        bannerUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Container(
                          color: colorScheme.primaryContainer,
                        ),
                      )
                    else
                      Container(
                        color: colorScheme.primaryContainer,
                      ),

                    // Overlay gelap agar teks & foto company mudah terbaca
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

                    // Foto Company + Nama & ID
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
                                  backgroundImage:
                                      photoUrl != null ? NetworkImage(photoUrl) : null,
                                  child: photoUrl == null
                                      ? Icon(
                                          Icons.storefront,
                                          size: 28,
                                          color: colorScheme.primary,
                                        )
                                      : null,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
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
                                        'ID: $sellerId',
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
                leading: const Icon(Icons.home_outlined),
                title: const Text('Dashboard'),
                selected: currentIndex == 0,
                onTap: () {
                  Navigator.of(context).pop();
                  onSelectTab(0);
                },
              ),
              ListTile(
                leading: const Icon(Icons.inventory_2_outlined),
                title: const Text('Kelola Produk'),
                selected: currentIndex == 1,
                onTap: () {
                  Navigator.of(context).pop();
                  onSelectTab(1);
                },
              ),
              ListTile(
                leading: const Icon(Icons.point_of_sale),
                title: const Text('Transaksi & Order'),
                selected: currentIndex == 2,
                onTap: () {
                  Navigator.of(context).pop();
                  onSelectTab(2);
                },
              ),
              ListTile(
                leading: const Icon(Icons.business_outlined),
                title: const Text('Profil Perusahaan'),
                selected: currentIndex == 3,
                onTap: () {
                  Navigator.of(context).pop();
                  onSelectTab(3);
                },
              ),
              if (onOpenSettings != null) ...[
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.settings_outlined),
                  title: const Text('Pengaturan Aplikasi'),
                  onTap: () {
                    Navigator.of(context).pop();
                    onOpenSettings?.call();
                  },
                ),
              ],
              if (onLogout != null)
                ListTile(
                  leading: const Icon(Icons.logout),
                  title: const Text('Keluar'),
                  onTap: () {
                    Navigator.of(context).pop();
                    onLogout?.call();
                  },
                ),
            ],
          );
        },
      ),
    );
  }
}

class _HomeDashboardTab extends StatelessWidget {
  final String sellerId;
  final String? sellerName;
  final RtdbService rtdbService;
  final String Function(int amount) formatCurrency;
  final ValueChanged<int> onNavigateTab;

  const _HomeDashboardTab({
    required this.sellerId,
    required this.sellerName,
    required this.rtdbService,
    required this.formatCurrency,
    required this.onNavigateTab,
  });

  int _countProducts(dynamic raw) {
    if (raw is! Map) return 0;
    return raw.length;
  }

  int _countLowStock(dynamic raw) {
    if (raw is! Map) return 0;
    int low = 0;
    raw.forEach((_, value) {
      if (value is Map) {
        final stock = (value['stock'] as num?)?.toInt() ?? 0;
        if (stock <= 5) low++;
      }
    });
    return low;
  }

  int _sumTransactions(dynamic raw) {
    if (raw is! Map) return 0;
    int total = 0;
    raw.forEach((_, value) {
      if (value is Map) {
        total += (value['totalAmount'] as num?)?.toInt() ?? 0;
      }
    });
    return total;
  }

  int _countOrders(dynamic raw) {
    if (raw is! Map) return 0;
    return raw.length;
  }

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).padding.bottom + 24;

    return StreamBuilder(
      stream: rtdbService.stream('seller_products/$sellerId'),
      builder: (context, productSnap) {
        final productRaw = productSnap.data?.snapshot.value;
        final totalProducts = _countProducts(productRaw);
        final lowStockCount = _countLowStock(productRaw);

        return StreamBuilder(
          stream: rtdbService.stream('seller_transactions/$sellerId'),
          builder: (context, txSnap) {
            final totalSales = _sumTransactions(txSnap.data?.snapshot.value);

            return StreamBuilder(
              stream: rtdbService.stream('seller_orders/$sellerId'),
              builder: (context, orderSnap) {
                final totalOrders = _countOrders(
                  orderSnap.data?.snapshot.value,
                );

                return ListView(
                  padding: EdgeInsets.fromLTRB(16, 16, 16, bottomPadding),
                  children: [
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Selamat datang,',
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              sellerName?.trim().isNotEmpty == true
                                  ? sellerName!
                                  : 'Seller ($sellerId)',
                              style: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Pantau stok produk, catat transaksi kasir, dan kelola pesanan secara real-time.',
                              style: TextStyle(fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                      childAspectRatio: 1.35,
                      children: [
                        _StatCard(
                          title: 'Total Produk',
                          value: '$totalProducts item',
                          subtitle: 'Stok menipis (<=5): $lowStockCount',
                          icon: Icons.inventory_2_outlined,
                          onTap: () => onNavigateTab(1),
                        ),
                        _StatCard(
                          title: 'Total Penjualan',
                          value: 'Rp ${formatCurrency(totalSales)}',
                          subtitle: 'Akumulasi transaksi',
                          icon: Icons.payments_outlined,
                          onTap: () => onNavigateTab(2),
                        ),
                        _StatCard(
                          title: 'Order Masuk',
                          value: '$totalOrders order',
                          subtitle: 'Lihat daftar pesanan',
                          icon: Icons.receipt_long_outlined,
                          onTap: () => onNavigateTab(2),
                        ),
                        _StatCard(
                          title: 'Profil Toko',
                          value: 'Perusahaan',
                          subtitle: 'Jam kerja & info toko',
                          icon: Icons.business_outlined,
                          onTap: () => onNavigateTab(3),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Aksi Cepat',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () => onNavigateTab(2),
                            icon: const Icon(Icons.point_of_sale),
                            label: const Text('Buat Transaksi'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton.tonalIcon(
                            onPressed: () => onNavigateTab(1),
                            icon: const Icon(Icons.add_box_outlined),
                            label: const Text('Kelola Produk'),
                          ),
                        ),
                      ],
                    ),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  const _StatCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Icon(icon, size: 20),
                ],
              ),
              Text(
                value,
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                subtitle,
                style: const TextStyle(fontSize: 11),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}