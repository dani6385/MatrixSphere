import 'package:flutter/material.dart';

class SystemMainDrawer extends StatelessWidget {
  final String ecosystemName;
  final String adminLabel;
  final int selectedTabIndex;
  final ValueChanged<int>? onSelectTab;
  final VoidCallback? onOpenApprovalLog;
  final VoidCallback? onBackHome;

  const SystemMainDrawer({
    super.key,
    this.ecosystemName = 'Ecosystem System Monitor',
    this.adminLabel = 'Shop Sphere • Seller Sphere • Admin Mikrotik • Client Connect',
    this.selectedTabIndex = 0,
    this.onSelectTab,
    this.onOpenApprovalLog,
    this.onBackHome,
  });

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: Column(
        children: [
          UserAccountsDrawerHeader(
            accountName: Text(ecosystemName),
            accountEmail: Text(
              adminLabel,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            currentAccountPicture: const CircleAvatar(
              child: Icon(Icons.admin_panel_settings, size: 34),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.verified_user_outlined),
            title: const Text('Approval'),
            selected: selectedTabIndex == 0,
            onTap: () {
              Navigator.pop(context);
              onSelectTab?.call(0);
            },
          ),
          ListTile(
            leading: const Icon(Icons.gavel_outlined),
            title: const Text('Pelanggaran Toko'),
            selected: selectedTabIndex == 1,
            onTap: () {
              Navigator.pop(context);
              onSelectTab?.call(1);
            },
          ),
          ListTile(
            leading: const Icon(Icons.support_agent_outlined),
            title: const Text('Komplenan Pelanggan'),
            selected: selectedTabIndex == 2,
            onTap: () {
              Navigator.pop(context);
              onSelectTab?.call(2);
            },
          ),
          ListTile(
            leading: const Icon(Icons.groups_outlined),
            title: const Text('Grafik Penggunaan User'),
            selected: selectedTabIndex == 3,
            onTap: () {
              Navigator.pop(context);
              onSelectTab?.call(3);
            },
          ),
          const Spacer(),
          const Divider(),
          if (onOpenApprovalLog != null)
            ListTile(
              leading: const Icon(Icons.fact_check_outlined),
              title: const Text('Log Approval Pekerja'),
              onTap: () {
                Navigator.pop(context);
                onOpenApprovalLog?.call();
              },
            ),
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
