import 'package:flutter/material.dart';

class SummaryMainDrawer extends StatelessWidget {
  final String summaryTitle;
  final String summaryPeriod;
  final String bannerUrl;
  final String summaryPhotoUrl;

  const SummaryMainDrawer({
    super.key,
    this.summaryTitle = 'Executive Summary',
    this.summaryPeriod = 'Periode Desember 2026',
    this.bannerUrl =
        'https://images.unsplash.com/photo-1551288049-bebda4e38f71?w=1200',
    this.summaryPhotoUrl =
        'https://images.unsplash.com/photo-1460925895917-afdab827c52f?w=400',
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
                // Banner Summary
                Image.network(
                  bannerUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
                // Overlay gelap agar teks terbaca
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
                // Foto & Info Summary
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
                            summaryPhotoUrl,
                            width: 60,
                            height: 60,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => const Icon(
                              Icons.analytics,
                              size: 32,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        summaryTitle,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        summaryPeriod,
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
            leading: const Icon(Icons.insights_outlined),
            title: const Text('Ringkasan Utama'),
            onTap: () => Navigator.pop(context),
          ),
          ListTile(
            leading: const Icon(Icons.bar_chart_outlined),
            title: const Text('Grafik Performa'),
            onTap: () => Navigator.pop(context),
          ),
          ListTile(
            leading: const Icon(Icons.table_chart_outlined),
            title: const Text('Rekapitulasi Data'),
            onTap: () => Navigator.pop(context),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.picture_as_pdf_outlined),
            title: const Text('Ekspor Laporan'),
            onTap: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }
}
