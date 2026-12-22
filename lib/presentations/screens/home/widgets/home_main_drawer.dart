import 'package:flutter/material.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';

class HomeMainDrawer extends StatelessWidget {
  final String companyName;
  final String companyTagline;
  final String bannerUrl;
  final String logoUrl;
  final VoidCallback? onCompanyProfileTap;
  final VoidCallback? onManagementTap;

  const HomeMainDrawer({
    super.key,
    this.companyName = 'PT Nusantara Karya',
    this.companyTagline = 'Solusi Digital Terpercaya',
    this.bannerUrl =
        'https://images.unsplash.com/photo-1486406146926-c627a92ad1ab?w=1200',
    this.logoUrl =
        'https://images.unsplash.com/photo-1560179707-f14e90ef3623?w=400',
    this.onCompanyProfileTap,
    this.onManagementTap,
  });

  void _openCompanyProfile(BuildContext context) {
    Navigator.pop(context); // Tutup drawer dulu
    if (onCompanyProfileTap != null) {
      onCompanyProfileTap!();
      return;
    }
    AppNavigation.pushToCompanyProfile(context);
  }
  void _openManagement(BuildContext context) {
    Navigator.pop(context); // Tutup drawer dulu
    if (onManagementTap != null) {
      onManagementTap!();
      return;
    }
    // Jika AppNavigation sudah punya helper khusus, ganti baris di bawah menjadi:
    // AppNavigation.pushToManagement(context);
    AppNavigation.pushToManagement(context);
  }

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          SizedBox(
            height: 210,
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Banner Perusahaan (bisa diklik)
                Positioned.fill(
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => _openCompanyProfile(context),
                      child: Image.network(
                        bannerUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Container(
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    ),
                  ),
                ),
                // Overlay gelap agar teks terbaca (abaikan klik agar tembus ke banner)
                IgnorePointer(
                  child: Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black26,
                          Colors.black87,
                        ],
                      ),
                    ),
                  ),
                ),
                // Foto / Logo & Info Perusahaan
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 40, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      // Foto / Logo Profil Company (bisa diklik terpisah dengan efek ripple)
                      Material(
                        color: Colors.white,
                        shape: const CircleBorder(),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () => _openCompanyProfile(context),
                          child: SizedBox(
                            width: 64,
                            height: 64,
                            child: Padding(
                              padding: const EdgeInsets.all(2),
                              child: ClipOval(
                                child: Image.network(
                                  logoUrl,
                                  width: 60,
                                  height: 60,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => const Icon(
                                    Icons.business,
                                    size: 32,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      IgnorePointer(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              companyName,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              companyTagline,
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          ListTile(
            leading: const Icon(Icons.home_outlined),
            title: const Text('Beranda'),
            onTap: () => Navigator.pop(context),
          ),
          ListTile(
            leading: const Icon(Icons.groups_outlined),
            title: const Text('Manajemen Pekerja'),
            onTap: () => _openManagement(context),
          ),
          ListTile(
            leading: const Icon(Icons.inventory_2_outlined),
            title: const Text('Layanan & Produk'),
            onTap: () => Navigator.pop(context),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.support_agent_outlined),
            title: const Text('Hubungi Kami'),
            onTap: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }
}