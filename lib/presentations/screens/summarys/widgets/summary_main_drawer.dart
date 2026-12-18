import 'package:flutter/material.dart';

enum RevenuePeriod { hour, day, month, year }

class SummaryMainDrawer extends StatelessWidget {
  final String businessName;
  final String currencyLabel;
  final RevenuePeriod selectedPeriod;
  final ValueChanged<RevenuePeriod>? onSelectPeriod;
  final VoidCallback? onBackHome;

  const SummaryMainDrawer({
    super.key,
    this.businessName = 'Revenue Summary',
    this.currencyLabel = 'IDR (Rp)',
    this.selectedPeriod = RevenuePeriod.day,
    this.onSelectPeriod,
    this.onBackHome,
  });

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: Column(
        children: [
          UserAccountsDrawerHeader(
            accountName: Text(businessName),
            accountEmail: Text('Mata Uang: $currencyLabel'),
            currentAccountPicture: const CircleAvatar(
              child: Icon(Icons.bar_chart, size: 34),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.schedule),
            title: const Text('Pendapatan per Jam'),
            selected: selectedPeriod == RevenuePeriod.hour,
            onTap: () {
              Navigator.pop(context);
              onSelectPeriod?.call(RevenuePeriod.hour);
            },
          ),
          ListTile(
            leading: const Icon(Icons.today),
            title: const Text('Pendapatan per Hari'),
            selected: selectedPeriod == RevenuePeriod.day,
            onTap: () {
              Navigator.pop(context);
              onSelectPeriod?.call(RevenuePeriod.day);
            },
          ),
          ListTile(
            leading: const Icon(Icons.calendar_month),
            title: const Text('Pendapatan per Bulan'),
            selected: selectedPeriod == RevenuePeriod.month,
            onTap: () {
              Navigator.pop(context);
              onSelectPeriod?.call(RevenuePeriod.month);
            },
          ),
          ListTile(
            leading: const Icon(Icons.date_range),
            title: const Text('Pendapatan per Tahun'),
            selected: selectedPeriod == RevenuePeriod.year,
            onTap: () {
              Navigator.pop(context);
              onSelectPeriod?.call(RevenuePeriod.year);
            },
          ),
          const Spacer(),
          const Divider(),
          if (onBackHome != null)
            ListTile(
              leading: const Icon(Icons.arrow_back),
              title: const Text('Kembali'),
              onTap: () {
                Navigator.pop(context);
                onBackHome?.call();
              },
            ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
