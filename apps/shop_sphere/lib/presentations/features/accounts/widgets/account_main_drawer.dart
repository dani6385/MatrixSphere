import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class AccountMainDrawer extends StatelessWidget {
  final String userName;
  final String userRole;
  final String userEmail;
  final VoidCallback? onLogout;

  const AccountMainDrawer({
    super.key,
    this.userName = 'Admin Matrix',
    this.userRole = 'Administrator',
    this.userEmail = 'admin@matrixsphere.local',
    this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Drawer(
      child: Column(
        children: [
          UserAccountsDrawerHeader(
            decoration: BoxDecoration(
              color: theme.colorScheme.primary,
            ),
            currentAccountPicture: CircleAvatar(
              backgroundColor: theme.colorScheme.onPrimary,
              child: Text(
                userName.isNotEmpty ? userName[0].toUpperCase() : 'A',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.primary,
                ),
              ),
            ),
            accountName: Text(
              userName,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            accountEmail: Text('$userRole • $userEmail'),
          ),
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                _buildDrawerItem(
                  context,
                  icon: Icons.home_outlined,
                  label: 'Matrix Home',
                  route: '/home',
                ),
                _buildDrawerItem(
                  context,
                  icon: Icons.badge_outlined,
                  label: 'Attendance',
                  route: '/attendance',
                ),
                _buildDrawerItem(
                  context,
                  icon: Icons.monitor_heart_outlined,
                  label: 'Monitor',
                  route: '/monitor',
                ),
                _buildDrawerItem(
                  context,
                  icon: Icons.bar_chart_outlined,
                  label: 'Summary',
                  route: '/summary',
                ),
                _buildDrawerItem(
                  context,
                  icon: Icons.settings_applications_outlined,
                  label: 'System',
                  route: '/system',
                ),
                const Divider(),
                _buildDrawerItem(
                  context,
                  icon: Icons.account_circle,
                  label: 'Account',
                  route: '/account',
                  isSelected: true,
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.red),
            title: const Text(
              'Logout',
              style: TextStyle(color: Colors.red, fontWeight: FontWeight.w600),
            ),
            onTap: () {
              Navigator.of(context).pop();
              if (onLogout != null) onLogout!();
            },
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _buildDrawerItem(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String route,
    bool isSelected = false,
  }) {
    final theme = Theme.of(context);

    return ListTile(
      leading: Icon(
        icon,
        color: isSelected ? theme.colorScheme.primary : null,
      ),
      title: Text(
        label,
        style: TextStyle(
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          color: isSelected ? theme.colorScheme.primary : null,
        ),
      ),
      selected: isSelected,
      selectedTileColor: theme.colorScheme.primary.withValues(alpha: 0.08),
      onTap: () {
        Navigator.of(context).pop();
        if (!isSelected) {
          context.go(route);
        }
      },
    );
  }
}
