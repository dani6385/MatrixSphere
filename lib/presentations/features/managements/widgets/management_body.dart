import 'package:flutter/material.dart';

enum WorkerStatus { active, leave, inactive }

@immutable
class WorkerItem {
  final String id;
  final String name;
  final String role;
  final String department;
  final String avatarUrl;
  final WorkerStatus status;

  const WorkerItem({
    required this.id,
    required this.name,
    required this.role,
    required this.department,
    required this.avatarUrl,
    this.status = WorkerStatus.active,
  });
}

class ManagementBody extends StatefulWidget {
  final List<WorkerItem> workers;
  final String searchQuery;
  final ValueChanged<WorkerItem>? onWorkerTap;
  final ValueChanged<WorkerItem>? onWorkerMoreTap;

  const ManagementBody({
    super.key,
    required this.workers,
    this.searchQuery = '',
    this.onWorkerTap,
    this.onWorkerMoreTap,
  });

  @override
  State<ManagementBody> createState() => _ManagementBodyState();
}

class _ManagementBodyState extends State<ManagementBody> {
  WorkerStatus? _selectedStatus;

  List<WorkerItem> get _filteredWorkers {
    final query = widget.searchQuery.trim().toLowerCase();
    return widget.workers.where((worker) {
      final matchesStatus =
          _selectedStatus == null || worker.status == _selectedStatus;
      final matchesQuery =
          query.isEmpty ||
          worker.name.toLowerCase().contains(query) ||
          worker.role.toLowerCase().contains(query) ||
          worker.department.toLowerCase().contains(query);
      return matchesStatus && matchesQuery;
    }).toList();
  }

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
    final items = _filteredWorkers;

    return SafeArea(
      child: Column(
        children: [
          // Filter Status Pekerja
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
                ChoiceChip(
                  label: Text('Semua (${widget.workers.length})'),
                  selected: _selectedStatus == null,
                  onSelected: (_) => setState(() => _selectedStatus = null),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Aktif'),
                  selected: _selectedStatus == WorkerStatus.active,
                  onSelected: (_) => setState(
                    () =>
                        _selectedStatus = _selectedStatus == WorkerStatus.active
                        ? null
                        : WorkerStatus.active,
                  ),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Cuti'),
                  selected: _selectedStatus == WorkerStatus.leave,
                  onSelected: (_) => setState(
                    () =>
                        _selectedStatus = _selectedStatus == WorkerStatus.leave
                        ? null
                        : WorkerStatus.leave,
                  ),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Nonaktif'),
                  selected: _selectedStatus == WorkerStatus.inactive,
                  onSelected: (_) => setState(
                    () => _selectedStatus =
                        _selectedStatus == WorkerStatus.inactive
                        ? null
                        : WorkerStatus.inactive,
                  ),
                ),
              ],
            ),
          ),

          // Daftar Pekerja
          Expanded(
            child: items.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'Tidak ada data pekerja yang cocok.',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final worker = items[index];
                      final (statusLabel, statusColor) = _statusMeta(
                        worker.status,
                        colorScheme,
                      );

                      return Card(
                        margin: EdgeInsets.zero,
                        child: ListTile(
                          // Di dalam ListTile pada management_body.dart
                          onTap: widget.onWorkerTap == null
                              ? null
                              : () => widget.onWorkerTap!(worker),

                          leading: CircleAvatar(
                            backgroundColor:
                                colorScheme.surfaceContainerHighest,
                            backgroundImage: NetworkImage(worker.avatarUrl),
                            onBackgroundImageError: (_, _) {},
                            child: worker.avatarUrl.isEmpty
                                ? const Icon(Icons.person)
                                : null,
                          ),
                          title: Text(
                            worker.name,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            '${worker.role} • ${worker.department}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: statusColor.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  statusLabel,
                                  style: TextStyle(
                                    color: statusColor,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              if (widget.onWorkerMoreTap != null)
                                IconButton(
                                  icon: const Icon(Icons.more_vert),
                                  onPressed: () =>
                                      widget.onWorkerMoreTap!(worker),
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
