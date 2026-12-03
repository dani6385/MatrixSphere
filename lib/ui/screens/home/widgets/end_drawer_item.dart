import 'package:flutter/material.dart';
import 'package:matrix_sphere/widgets/app_end_drawer.dart';

class HomeAppEndDrawer extends StatelessWidget {
  final String currentRoute;
  final String? userName;
  final String? userEmail;
  final VoidCallback? onRefreshChildData;
  final VoidCallback? onLogoutSuccess;

  const HomeAppEndDrawer({
    super.key,
    required this.currentRoute,
    this.userName,
    this.userEmail,
    this.onRefreshChildData,
    this.onLogoutSuccess,
  });

  @override
  Widget build(BuildContext context) {
    final items = getEndDrawerItems(
      context,
      currentRoute: currentRoute,
      onRefreshChildData: onRefreshChildData,
      onLogoutSuccess: onLogoutSuccess,
    );
    final bottomPadding = MediaQuery.paddingOf(context).bottom + 16;

    return Drawer(
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            ListTile(
              leading: const Icon(Icons.tune_outlined),
              title: Text(
                (userName != null && userName!.isNotEmpty)
                    ? userName!
                    : 'Menu Lainnya',
              ),
              subtitle: (userEmail != null && userEmail!.isNotEmpty)
                  ? Text(userEmail!)
                  : const Text('Pengaturan & Sesi Akun'),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView.separated(
                padding: EdgeInsets.only(bottom: bottomPadding),
                itemCount: items.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final item = items[index];
                  final isLogout = item.title.toLowerCase() == 'logout';
                  final accentColor = isLogout ? Colors.red : null;

                  return ListTile(
                    leading: Icon(item.icon, color: accentColor),
                    title: Text(
                      item.title,
                      style: TextStyle(
                        color: accentColor,
                        fontWeight:
                            isLogout ? FontWeight.w600 : FontWeight.w500,
                      ),
                    ),
                    subtitle: Text(item.label),
                    onTap: item.onTap,
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}