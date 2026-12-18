import 'package:flutter/material.dart';

enum HomeNavSection {
  home,
  systems,
  analytics,
  transactions,
  attendance,
  messages,
  notifications,
  profile,
}

class HomeMainDrawer extends StatelessWidget {
  final HomeNavSection activeSection;
  final ValueChanged<HomeNavSection> onSelectSection;
  final VoidCallback? onLogout;

  const HomeMainDrawer({
    super.key,
    required this.activeSection,
    required this.onSelectSection,
    this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Drawer(
      child: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [colorScheme.primary, colorScheme.primaryContainer],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: colorScheme.surface,
                    child: Icon(
                      Icons.hub_rounded,
                      color: colorScheme.primary,
                      size: 28,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Matrix Sphere',
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: colorScheme.onPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    'Navigasi Utama & Ekosistem',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onPrimary.withValues(alpha: 0.88),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 8),
                children: [
                  _buildTile(
                    context: context,
                    section: HomeNavSection.home,
                    icon: Icons.home_rounded,
                    label: 'Home',
                  ),
                  _buildTile(
                    context: context,
                    section: HomeNavSection.systems,
                    icon: Icons.admin_panel_settings_rounded,
                    label: 'Systems',
                  ),
                  _buildTile(
                    context: context,
                    section: HomeNavSection.analytics,
                    icon: Icons.bar_chart_rounded,
                    label: 'Analytics & Summary',
                  ),
                  _buildTile(
                    context: context,
                    section: HomeNavSection.transactions,
                    icon: Icons.monitor_heart_outlined,
                    label: 'Monitor & Transactions',
                  ),
                  _buildTile(
                    context: context,
                    section: HomeNavSection.attendance,
                    icon: Icons.fingerprint_rounded,
                    label: 'Attendance',
                  ),
                  const Divider(height: 20),
                  _buildTile(
                    context: context,
                    section: HomeNavSection.messages,
                    icon: Icons.chat_bubble_outline_rounded,
                    label: 'Messages',
                  ),
                  _buildTile(
                    context: context,
                    section: HomeNavSection.notifications,
                    icon: Icons.notifications_none_rounded,
                    label: 'Notifications',
                  ),
                  _buildTile(
                    context: context,
                    section: HomeNavSection.profile,
                    icon: Icons.person_outline_rounded,
                    label: 'User Profile',
                  ),
                ],
              ),
            ),
            if (onLogout != null) ...[
              const Divider(height: 1),
              ListTile(
                leading: Icon(Icons.logout_rounded, color: colorScheme.error),
                title: Text(
                  'Keluar',
                  style: TextStyle(
                    color: colorScheme.error,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                onTap: () {
                  Navigator.of(context).pop();
                  onLogout!();
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildTile({
    required BuildContext context,
    required HomeNavSection section,
    required IconData icon,
    required String label,
  }) {
    final isSelected = activeSection == section;
    return ListTile(
      selected: isSelected,
      leading: Icon(icon),
      title: Text(label),
      onTap: () {
        Navigator.of(context).pop();
        onSelectSection(section);
      },
    );
  }
}
