import 'package:flutter/material.dart';
import 'package:matrix_sphere/presentations/screens/summarys/data/summary_data.dart';

class SummaryMainDrawer extends StatelessWidget {
  final String summaryTitle;
  final String summaryPeriod;
  final String bannerUrl;
  final String summaryPhotoUrl;
  final SummaryPeriod activePeriod;
  final ValueChanged<SummaryPeriod>? onSelectPeriod;
  final VoidCallback? onExportReport;

  const SummaryMainDrawer({
    super.key,
    this.summaryTitle = 'Executive Summary',
    this.summaryPeriod = 'Periode Desember 2026',
    this.bannerUrl =
        'https://images.unsplash.com/photo-1551288049-bebda4e38f71?w=1200',
    this.summaryPhotoUrl =
        'https://images.unsplash.com/photo-1460925895917-afdab827c52f?w=400',
    this.activePeriod = SummaryPeriod.month,
    this.onSelectPeriod,
    this.onExportReport,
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
                  errorBuilder: (_, _, _) => Container(color: scheme.primary),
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
                            summaryPhotoUrl,
                            width: 60,
                            height: 60,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) =>
                                const Icon(Icons.analytics, size: 32),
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
            leading: const Icon(Icons.emoji_events_outlined),
            title: const Text('Seller Berprestasi'),
            selected: activePeriod == SummaryPeriod.month,
            onTap: () {
              Navigator.pop(context);
              onSelectPeriod?.call(SummaryPeriod.month);
            },
          ),
          ListTile(
            leading: const Icon(Icons.today_outlined),
            title: const Text('Performa Hari Ini'),
            selected: activePeriod == SummaryPeriod.today,
            onTap: () {
              Navigator.pop(context);
              onSelectPeriod?.call(SummaryPeriod.today);
            },
          ),
          ListTile(
            leading: const Icon(Icons.compare_arrows_outlined),
            title: const Text('Rekomendasi Lintas Aplikasi'),
            selected: activePeriod == SummaryPeriod.compare,
            onTap: () {
              Navigator.pop(context);
              onSelectPeriod?.call(SummaryPeriod.compare);
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.picture_as_pdf_outlined),
            title: const Text('Ekspor Laporan'),
            onTap: () {
              Navigator.pop(context);
              onExportReport?.call();
            },
          ),
        ],
      ),
    );
  }
}