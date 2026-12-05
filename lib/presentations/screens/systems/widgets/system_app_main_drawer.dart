import 'package:flutter/material.dart';
import 'package:matrix_sphere/models/system_overview_model.dart';

class SystemAppMainDrawer extends StatelessWidget {
  final SystemActorScope actorScope;
  final int selectedIndex;
  final ValueChanged<int> onSelectSection;

  const SystemAppMainDrawer({
    super.key,
    required this.actorScope,
    this.selectedIndex = 0,
    required this.onSelectSection, required bool isMatrixSphereAdmin, String? currentSellerId,
  });

  bool get _isMatrixSphereAdmin =>
      actorScope == SystemActorScope.matrixSphere;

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
                    _isMatrixSphereAdmin
                        ? 'Matrix Sphere System'
                        : 'Seller System',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _isMatrixSphereAdmin
                        ? 'Monitoring, Approval & Pelanggaran'
                        : 'Operasional & Absensi Pekerja Seller',
                    style: theme.textTheme.bodySmall?.copyWith(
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
            if (_isMatrixSphereAdmin)
              ListTile(
                leading: const Icon(Icons.gavel_outlined),
                title: const Text('Pelanggaran Seller'),
                selected: selectedIndex == 2,
                onTap: () {
                  Navigator.of(context).pop();
                  onSelectSection(2);
                },
              ),
            ListTile(
              leading: const Icon(Icons.badge_outlined),
              title: Text(
                _isMatrixSphereAdmin ? 'Absensi Pekerja' : 'Absensi Pekerja Seller',
              ),
              selected: selectedIndex == (_isMatrixSphereAdmin ? 3 : 2),
              onTap: () {
                Navigator.of(context).pop();
                onSelectSection(_isMatrixSphereAdmin ? 3 : 2);
              },
            ),
          ],
        ),
      ),
    );
  }
}