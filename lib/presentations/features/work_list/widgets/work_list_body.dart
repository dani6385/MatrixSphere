import 'package:flutter/material.dart';

class WorkWorkerItem {
  final String uid;
  final String employeeId;
  final String name;
  final String? photoUrl;
  final String? bannerUrl;
  final String roleLabel;
  final String shopOrDivision;
  final bool active;
  final String? sellerStatusLabel;

  const WorkWorkerItem({
    required this.uid,
    this.employeeId = '',
    this.name = '',
    this.photoUrl,
    this.bannerUrl,
    this.roleLabel = 'Staff',
    this.shopOrDivision = '-',
    this.active = true,
    this.sellerStatusLabel,
  });
}

class WorkListBody extends StatelessWidget {
  final List<WorkWorkerItem> workers;
  final bool isLoading;
  final bool isBusy;
  final bool canAddWorker;
  final String? errorMessage;
  final TextEditingController searchController;
  final bool onlyActive;
  final ValueChanged<bool> onOnlyActiveChanged;
  final Future<void> Function() onRefresh;
  final VoidCallback onScanQrAddWorker;
  final ValueChanged<WorkWorkerItem>? onAvatarTap;
  final ValueChanged<WorkWorkerItem> onWorkerTap;

  const WorkListBody({
    super.key,
    required this.workers,
    required this.isLoading,
    required this.isBusy,
    required this.canAddWorker,
    this.errorMessage,
    required this.searchController,
    required this.onlyActive,
    required this.onOnlyActiveChanged,
    required this.onRefresh,
    required this.onScanQrAddWorker,
    this.onAvatarTap,
    required this.onWorkerTap,
  });


  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final query = searchController.text.trim().toLowerCase();

    final filtered = workers.where((w) {
      if (onlyActive && !w.active) return false;
      if (query.isEmpty) return true;
      return w.name.toLowerCase().contains(query) ||
          w.uid.toLowerCase().contains(query) ||
          w.employeeId.toLowerCase().contains(query) ||
          w.shopOrDivision.toLowerCase().contains(query);
    }).toList();

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: searchController,
                  enabled: !isBusy,
                  decoration: InputDecoration(
                    hintText: 'Cari nama, UID, ID pekerja, atau toko...',
                    prefixIcon: const Icon(Icons.search_rounded),
                    filled: true,
                    fillColor: colorScheme.surfaceContainerLow,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                        color: colorScheme.outlineVariant.withValues(
                          alpha: 0.6,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (canAddWorker) ...[
                const SizedBox(width: 10),
                FilledButton.tonalIcon(
                  onPressed: isBusy ? null : onScanQrAddWorker,
                  icon: const Icon(Icons.qr_code_scanner_rounded, size: 18),
                  label: const Text('Scan QR'),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              FilterChip(
                label: const Text('Hanya Aktif'),
                selected: onlyActive,
                onSelected: isBusy ? null : onOnlyActiveChanged,
              ),
              const SizedBox(width: 10),
              Text(
                '${filtered.length} pekerja',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          if (errorMessage != null && errorMessage!.trim().isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colorScheme.errorContainer.withValues(alpha: 0.72),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                errorMessage!.trim(),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onErrorContainer,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          if (filtered.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 48),
              child: Column(
                children: [
                  Icon(
                    Icons.groups_outlined,
                    size: 46,
                    color: colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Belum ada pekerja terdaftar',
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            )
          else
            for (final worker in filtered) ...[
              Card(
                elevation: 0,
                margin: EdgeInsets.zero,
                color: colorScheme.surfaceContainerLow,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(
                    color: colorScheme.outlineVariant.withValues(alpha: 0.5),
                  ),
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  leading: GestureDetector(
                    onTap: isBusy
                        ? null
                        : () => (onAvatarTap ?? onWorkerTap)(worker),
                    child: Container(
                      width: 44,
                      height: 44,
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: worker.active
                            ? colorScheme.primaryContainer
                            : colorScheme.surfaceContainerHighest,
                      ),
                      child: (worker.photoUrl != null &&
                              worker.photoUrl!.trim().isNotEmpty)
                          ? Image.network(
                              worker.photoUrl!.trim(),
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => Icon(
                                Icons.person_rounded,
                                color: worker.active
                                    ? colorScheme.onPrimaryContainer
                                    : colorScheme.onSurfaceVariant,
                              ),
                            )
                          : Icon(
                              Icons.person_rounded,
                              color: worker.active
                                  ? colorScheme.onPrimaryContainer
                                  : colorScheme.onSurfaceVariant,
                            ),
                    ),
                  ),
                  title: Text(
                    worker.name.trim().isNotEmpty
                        ? worker.name.trim()
                        : 'Pekerja (${worker.uid})',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Text(
                    [
                      worker.roleLabel,
                      worker.shopOrDivision,
                      if (worker.employeeId.isNotEmpty) worker.employeeId,
                    ].join(' • '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: isBusy ? null : () => onWorkerTap(worker),
                ),
              ),
              const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }
}
