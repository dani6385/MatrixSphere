import 'package:flutter/material.dart';
import 'package:matrix_sphere/presentations/features/managements/widgets/management_body.dart';

class ManagementUserBody extends StatelessWidget {
  final WorkerItem worker;
  final ValueChanged<WorkerStatus>? onStatusChanged;

  const ManagementUserBody({
    super.key,
    required this.worker,
    this.onStatusChanged,
  });

  (String label, Color color) _statusMeta(
    WorkerStatus status,
    ColorScheme scheme,
  ) {
    switch (status) {
      case WorkerStatus.active:
        return ('Aktif', Colors.green);
      case WorkerStatus.leave:
        return ('Cuti', Colors.orange);
      case WorkerStatus.inactive:
        return ('Nonaktif', scheme.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final (statusLabel, statusColor) = _statusMeta(worker.status, colorScheme);

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Header Profil Pekerja
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                Container(
                  height: 110,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        colorScheme.primary,
                        colorScheme.primaryContainer,
                      ],
                    ),
                  ),
                ),
                Transform.translate(
                  offset: const Offset(0, -44),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      children: [
                        CircleAvatar(
                          radius: 46,
                          backgroundColor: colorScheme.surface,
                          child: CircleAvatar(
                            radius: 42,
                            backgroundColor: colorScheme.surfaceContainerHighest,
                            backgroundImage: NetworkImage(worker.avatarUrl),
                            onBackgroundImageError: (_, _) {},
                            child: worker.avatarUrl.isEmpty
                                ? const Icon(Icons.person, size: 38)
                                : null,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          worker.name,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          worker.role,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                        ),
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: statusColor.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Text(
                            statusLabel,
                            style: TextStyle(
                              color: statusColor,
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 8),

          // Informasi Pekerja
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.badge_outlined),
                  title: const Text('ID Pekerja'),
                  subtitle: Text(worker.id),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.work_outline),
                  title: const Text('Jabatan'),
                  subtitle: Text(worker.role),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.apartment_outlined),
                  title: const Text('Departemen'),
                  subtitle: Text(worker.department),
                ),
              ],
            ),
          ),

          if (onStatusChanged != null) ...[
            const SizedBox(height: 16),
            Text(
              'Ubah Status Kehadiran / Kerja',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 8),
            SegmentedButton<WorkerStatus>(
              segments: const [
                ButtonSegment(
                  value: WorkerStatus.active,
                  label: Text('Aktif'),
                  icon: Icon(Icons.check_circle_outline),
                ),
                ButtonSegment(
                  value: WorkerStatus.leave,
                  label: Text('Cuti'),
                  icon: Icon(Icons.beach_access_outlined),
                ),
                ButtonSegment(
                  value: WorkerStatus.inactive,
                  label: Text('Nonaktif'),
                  icon: Icon(Icons.block_outlined),
                ),
              ],
              selected: {worker.status},
              onSelectionChanged: (selection) {
                if (selection.isNotEmpty) {
                  onStatusChanged!(selection.first);
                }
              },
            ),
          ],
        ],
      ),
    );
  }
}
