import 'package:flutter/material.dart';
import 'package:shared_services/firebase/rtdb_service.dart';

class AppEndDrawer extends StatelessWidget {
  
  final String? currentSellerId;
  final VoidCallback? onOpenSettings;
  final VoidCallback? onOpenHelpCenter;
  final VoidCallback? onLogout;
  final String title;
  final IconData icon;
  final String label;
  final String route;
  final VoidCallback? onTap;

  const AppEndDrawer({
    super.key,
    
    this.currentSellerId,
    this.onOpenSettings,
    this.onOpenHelpCenter,
    this.onLogout,
    required this.title,
    required this.icon,
    required this.label,
    required this.route,
    this.onTap, required RtdbService dbService, required void Function() onBeforeNavigate, VoidCallback? onRefreshChildData, VoidCallback? onLogoutSuccess,
  });

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: SafeArea(
        child: Column(
          children: [
            ListTile(
              leading: const Icon(Icons.admin_panel_settings_outlined),
              title: const Text('Konteks Sistem'),
              subtitle: Text(title),
              onTap: onTap,
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView(
                children: [
                  if (onOpenSettings != null)
                    ListTile(
                      leading: const Icon(Icons.settings_outlined),
                      title: const Text('Pengaturan Aplikasi'),
                      onTap: () {
                        Navigator.of(context).pop();
                        onOpenSettings?.call();
                      },
                    ),
                  if (onOpenHelpCenter != null)
                    ListTile(
                      leading: const Icon(Icons.help_outline),
                      title: const Text('Pusat Bantuan'),
                      onTap: () {
                        Navigator.of(context).pop();
                        onOpenHelpCenter?.call();
                      },
                    ),
                ],
              ),
            ),
            if (onLogout != null) ...[
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.logout, color: Colors.red),
                title: const Text(
                  'Logout',
                  style: TextStyle(
                    color: Colors.red,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                onTap: () {
                  Navigator.of(context).pop();
                  onLogout?.call();
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}
