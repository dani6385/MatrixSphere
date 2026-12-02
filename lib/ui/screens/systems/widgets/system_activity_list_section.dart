import 'package:flutter/material.dart';
import 'package:matrix_sphere/models/system_overview_model.dart';

enum SystemSortOrder {
  az('Urutkan: A - Z'),
  za('Urutkan: Z - A');

  final String label;
  const SystemSortOrder(this.label);
}

class SystemListEntry {
  final String title;
  final String subtitle;
  final String trailingLabel;
  final Color trailingColor;
  final IconData icon;
  final Color iconColor;
  final String kind; // 'approval', 'violation', 'attendance'
  final String rawId;
  final bool isResolved;

  const SystemListEntry({
    required this.title,
    required this.subtitle,
    required this.trailingLabel,
    required this.trailingColor,
    required this.icon,
    required this.iconColor,
    required this.kind,
    required this.rawId,
    this.isResolved = false,
  });
}

class SystemActivityListSection extends StatelessWidget {
  final SystemDashboardData data;
  final bool isMatrixSphereAdmin;
  final SystemSortOrder sortOrder;
  final ValueChanged<SystemSortOrder> onSortChanged;
  final Future<void> Function(String approvalId, bool isApproved)?
  onProcessApproval;
  final Future<void> Function(String violationId)? onResolveViolation;

  const SystemActivityListSection({
    super.key,
    required this.data,
    required this.isMatrixSphereAdmin,
    required this.sortOrder,
    required this.onSortChanged,
    this.onProcessApproval,
    this.onResolveViolation,
  });

  List<SystemListEntry> _buildSortedEntries() {
    final entries = <SystemListEntry>[
      ...data.pendingApprovals.map(
        (a) => SystemListEntry(
          title: a.title,
          subtitle: 'Approval • ${a.category} • ${a.requesterName}',
          trailingLabel: a.status.toUpperCase(),
          trailingColor: Colors.orange,
          icon: Icons.fact_check_outlined,
          iconColor: Colors.orange,
          kind: 'approval',
          rawId: a.id,
        ),
      ),
      if (isMatrixSphereAdmin)
        ...data.sellerViolations.map((v) {
          final severityColor = v.severity == 'berat'
              ? Colors.red
              : v.severity == 'sedang'
              ? Colors.orange
              : Colors.amber.shade800;
          return SystemListEntry(
            title: '${v.sellerName} — ${v.violationType}',
            subtitle:
                'Pelanggaran Seller • Tingkat ${v.severity.toUpperCase()}',
            trailingLabel: v.isResolved ? 'SELESAI' : 'TINDAK',
            trailingColor: v.isResolved ? Colors.green : severityColor,
            icon: Icons.gavel_outlined,
            iconColor: severityColor,
            kind: 'violation',
            rawId: v.id,
            isResolved: v.isResolved,
          );
        }),
      ...(isMatrixSphereAdmin
              ? [
                  ...data.matrixSphereAttendances,
                  ...data.sellerWorkerAttendances,
                ]
              : data.sellerWorkerAttendances)
          .map(
            (att) => SystemListEntry(
              title: att.workerName,
              subtitle:
                  'Absensi • ${att.roleLabel} • ${att.employerScope} (${att.checkInTime})',
              trailingLabel: att.status,
              trailingColor: att.status == 'Hadir'
                  ? Colors.green
                  : Colors.orange,
              icon: Icons.badge_outlined,
              iconColor: Colors.blue,
              kind: 'attendance',
              rawId: att.id,
            ),
          ),
    ];

    entries.sort((a, b) {
      final cmp = a.title.toLowerCase().compareTo(b.title.toLowerCase());
      return sortOrder == SystemSortOrder.az ? cmp : -cmp;
    });

    return entries;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sortedEntries = _buildSortedEntries();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Daftar Aktivitas & Operasional',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 8),
            DropdownButton<SystemSortOrder>(
              value: sortOrder,
              underline: const SizedBox.shrink(),
              borderRadius: BorderRadius.circular(10),
              items: SystemSortOrder.values
                  .map(
                    (order) => DropdownMenuItem<SystemSortOrder>(
                      value: order,
                      child: Text(
                        order.label,
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) {
                  onSortChanged(value);
                }
              },
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (sortedEntries.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Center(child: Text('Belum ada data operasional.')),
          )
        else
          ...sortedEntries.map((entry) => _SystemEntryCard(
                entry: entry,
                onProcessApproval: onProcessApproval,
                onResolveViolation: onResolveViolation,
              )),
      ],
    );
  }
}

class _SystemEntryCard extends StatelessWidget {
  final SystemListEntry entry;
  final Future<void> Function(String approvalId, bool isApproved)?
  onProcessApproval;
  final Future<void> Function(String violationId)? onResolveViolation;

  const _SystemEntryCard({
    required this.entry,
    this.onProcessApproval,
    this.onResolveViolation,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 1,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  backgroundColor: entry.iconColor.withValues(alpha: 0.14),
                  child: Icon(entry.icon, color: entry.iconColor, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry.title,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        entry.subtitle,
                        style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  entry.trailingLabel,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: entry.trailingColor,
                  ),
                ),
              ],
            ),
            if (entry.kind == 'approval') ...[
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton(
                    onPressed: () async {
                      await onProcessApproval?.call(entry.rawId, false);
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Menolak: ${entry.title}')),
                      );
                    },
                    child: const Text('Tolak'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: () async {
                      await onProcessApproval?.call(entry.rawId, true);
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Menyetujui: ${entry.title}')),
                      );
                    },
                    child: const Text('Setujui'),
                  ),
                ],
              ),
            ] else if (entry.kind == 'violation' && !entry.isResolved) ...[
              const SizedBox(height: 6),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () async {
                    await onResolveViolation?.call(entry.rawId);
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Ditindaklanjuti: ${entry.title}'),
                      ),
                    );
                  },
                  child: const Text('Tandai Selesai'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}