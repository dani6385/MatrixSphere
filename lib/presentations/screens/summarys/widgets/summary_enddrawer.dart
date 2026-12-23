
import 'package:flutter/material.dart';
import 'package:matrix_sphere/presentations/screens/summarys/data/summary_data.dart';

class SummaryEndDrawer extends StatelessWidget {
  final String menuTitle;
  final String menuSubtitle;
  final String bannerUrl;
  final String menuPhotoUrl;
  final SummaryTier? selectedTier;
  final ValueChanged<SummaryTier?>? onSelectTier;
  final VoidCallback? onResetFilter;

  const SummaryEndDrawer({
    super.key,
    this.menuTitle = 'Menu Ringkasan',
    this.menuSubtitle = 'Filter tier seller & promo',
    this.bannerUrl =
        'https://images.unsplash.com/photo-1504868584819-f8e8b4b6d7e3?w=1200',
    this.menuPhotoUrl =
        'https://images.unsplash.com/photo-1543286386-713z548e4065?w=400',
    this.selectedTier,
    this.onSelectTier,
    this.onResetFilter,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          SizedBox(
            height: 210,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.network(
                  bannerUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(color: scheme.secondary),
                ),
                Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Colors.black26, Colors.black87],
                    ),
                  ),
                ),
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
                            errorBuilder: (_, _, _) =>
                                const Icon(Icons.menu_book, size: 32),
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
            leading: const Icon(Icons.workspace_premium_outlined),
            title: const Text('Platinum Seller'),
            selected: selectedTier == SummaryTier.platinum,
            onTap: () {
              Navigator.pop(context);
              onSelectTier?.call(SummaryTier.platinum);
            },
          ),
          ListTile(
            leading: const Icon(Icons.star_outline),
            title: const Text('Gold Seller'),
            selected: selectedTier == SummaryTier.gold,
            onTap: () {
              Navigator.pop(context);
              onSelectTier?.call(SummaryTier.gold);
            },
          ),
          ListTile(
            leading: const Icon(Icons.trending_up),
            title: const Text('Rising (Promo Aktif)'),
            selected: selectedTier == SummaryTier.rising,
            onTap: () {
              Navigator.pop(context);
              onSelectTier?.call(SummaryTier.rising);
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.refresh, color: Colors.blue),
            title: const Text(
              'Reset Filter',
              style: TextStyle(color: Colors.blue),
            ),
            onTap: () {
              Navigator.pop(context);
              onResetFilter?.call();
            },
          ),
        ],
      ),
    );
  }
}
