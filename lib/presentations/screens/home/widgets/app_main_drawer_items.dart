import 'package:flutter/material.dart';
import 'package:shared_services/firebase/rtdb_service.dart';

class AppMainDrawer extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onSelectSection;

  const AppMainDrawer({
    super.key,
    this.selectedIndex = 0,
    required this.onSelectSection,
    //required bool isMatrixSphereAdmin,
    String? currentSellerId,
    required RtdbService dbService,
    required void Function() onBeforeNavigate,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Drawer(
      child: SafeArea(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    'Matrix Sphere',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      color: theme.colorScheme.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Admin Panel',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onPrimaryContainer,
                    ),
                  ),
                ],
              ),
            ),
            ListTile(
              leading: const Icon(Icons.analytics_outlined),
              title: const Text('Analytics & Crashlytics'),
              selected: selectedIndex == 0,
              onTap: () {
                Navigator.of(context).pop();
                onSelectSection(0);
              },
            ),
            ListTile(
              leading: const Icon(Icons.fact_check_outlined),
              title: const Text('Approval'),
              selected: selectedIndex == 1,
              onTap: () {
                Navigator.of(context).pop();
                onSelectSection(1);
              },
            ),

            ListTile(
              leading: const Icon(Icons.gavel_outlined),
              title: const Text('Pelanggaran Seller'),
              selected: selectedIndex == 2,
              onTap: () {
                Navigator.of(context).pop();
                onSelectSection(2);
              },
            ),
          ],
        ),
      ),
    );
  }
}
