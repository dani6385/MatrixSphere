import 'package:flutter/material.dart';

class SummaryEndDrawer extends StatelessWidget {
  final String menuTitle;
  final String menuSubtitle;
  final String bannerUrl;
  final String menuPhotoUrl;

  const SummaryEndDrawer({
    super.key,
    this.menuTitle = 'Menu Ringkasan',
    this.menuSubtitle = 'Filter rentang waktu & kategori',
    this.bannerUrl =
        'https://images.unsplash.com/photo-1504868584819-f8e8b4b6d7e3?w=1200',
    this.menuPhotoUrl =
        'https://images.unsplash.com/photo-1543286386-713z548e4065?w=400',
  });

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
                // Banner Menu
                Image.network(
                  bannerUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(
                    color: Theme.of(context).colorScheme.secondary,
                  ),
                ),
                // Overlay gelap agar teks kontras
                Container(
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
                // Foto & Identitas Menu
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 40, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      CircleAvatar(
                        radius: 32,
                        backgroundColor: Colors.white,
                        child: ClipOval(
                          child: Image.network(
                            menuPhotoUrl,
                            width: 60,
                            height: 60,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => const Icon(
                              Icons.menu_book,
                              size: 32,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        menuTitle,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        menuSubtitle,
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
          ListTile(
            leading: const Icon(Icons.today_outlined),
            title: const Text('Hari Ini'),
            onTap: () => Navigator.pop(context),
          ),
          ListTile(
            leading: const Icon(Icons.date_range_outlined),
            title: const Text('Bulan Ini'),
            onTap: () => Navigator.pop(context),
          ),
          ListTile(
            leading: const Icon(Icons.compare_arrows_outlined),
            title: const Text('Bandingkan Periode'),
            onTap: () => Navigator.pop(context),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.refresh, color: Colors.blue),
            title: const Text(
              'Reset Filter',
              style: TextStyle(color: Colors.blue),
            ),
            onTap: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }
}
