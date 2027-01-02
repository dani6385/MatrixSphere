import 'package:flutter/material.dart';
import 'package:matrix_sphere/presentations/features/management/data/management_data.dart';


import 'management_form.dart';

/// Tampilan modular **Daftar Pekerja** dengan pilihan mode **List** atau **Grid**
/// serta pembacaan foto profil (`photoUrl`) dan banner (`bannerUrl`) pekerja.
class ManagementDirectoryBody extends StatelessWidget {
  final List<WorkerDirectoryItem> workers;
  final ManagementViewMode viewMode;
  final ValueChanged<ManagementViewMode> onViewModeChanged;
  final bool isLoading;
  final bool isBusy;
  final bool canRecruitWorker;
  final String? errorMessage;
  final TextEditingController searchController;
  final bool onlyActive;
  final ValueChanged<bool> onOnlyActiveChanged;
  final Future<void> Function() onRefresh;
  final VoidCallback onScanQrAddWorker;
  final ValueChanged<WorkerDirectoryItem> onWorkerTap;

  const ManagementDirectoryBody({
    super.key,
    required this.workers,
    required this.viewMode,
    required this.onViewModeChanged,
    required this.isLoading,
    required this.isBusy,
    required this.canRecruitWorker,
    this.errorMessage,
    required this.searchController,
    required this.onlyActive,
    required this.onOnlyActiveChanged,
    required this.onRefresh,
    required this.onScanQrAddWorker,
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
          w.email.toLowerCase().contains(query) ||
          w.uid.toLowerCase().contains(query) ||
          w.employeeId.toLowerCase().contains(query) ||
          w.roleLabel.toLowerCase().contains(query) ||
          w.shopOrDivision.toLowerCase().contains(query);
    }).toList();

    final bottomPad = 110 + MediaQuery.viewPaddingOf(context).bottom;

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: searchController,
                          enabled: !isBusy,
                          decoration: InputDecoration(
                            hintText: 'Cari nama, UID, role, atau toko...',
                            prefixIcon: const Icon(Icons.search_rounded),
                            isDense: true,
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
                      if (canRecruitWorker) ...[
                        const SizedBox(width: 8),
                        FilledButton.tonalIcon(
                          onPressed: isBusy ? null : onScanQrAddWorker,
                          icon: const Icon(
                            Icons.qr_code_scanner_rounded,
                            size: 18,
                          ),
                          label: const Text('Scan QR'),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      FilterChip(
                        visualDensity: VisualDensity.compact,
                        label: const Text('Hanya Aktif'),
                        selected: onlyActive,
                        onSelected: isBusy ? null : onOnlyActiveChanged,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${filtered.length} pekerja',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const Spacer(),
                      SegmentedButton<ManagementViewMode>(
                        showSelectedIcon: false,
                        style: SegmentedButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                        ),
                        segments: const [
                          ButtonSegment<ManagementViewMode>(
                            value: ManagementViewMode.list,
                            icon: Icon(Icons.view_list_rounded, size: 18),
                            tooltip: 'Tampilan List',
                          ),
                          ButtonSegment<ManagementViewMode>(
                            value: ManagementViewMode.grid,
                            icon: Icon(Icons.grid_view_rounded, size: 18),
                            tooltip: 'Tampilan Grid',
                          ),
                        ],
                        selected: <ManagementViewMode>{viewMode},
                        onSelectionChanged: isBusy
                            ? null
                            : (selection) {
                                if (selection.isNotEmpty) {
                                  onViewModeChanged(selection.first);
                                }
                              },
                      ),
                    ],
                  ),
                  if (errorMessage != null &&
                      errorMessage!.trim().isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: colorScheme.errorContainer.withValues(
                          alpha: 0.72,
                        ),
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
                ],
              ),
            ),
          ),
          if (filtered.isEmpty)
            SliverPadding(
              padding: EdgeInsets.fromLTRB(24, 56, 24, bottomPad),
              sliver: SliverToBoxAdapter(
                child: Column(
                  children: [
                    Icon(
                      Icons.groups_outlined,
                      size: 48,
                      color: colorScheme.onSurfaceVariant.withValues(
                        alpha: 0.55,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      query.isEmpty
                          ? (onlyActive && workers.isNotEmpty
                                ? '${workers.length} pekerja nonaktif disembunyikan — matikan filter "Hanya Aktif"'
                                : 'Belum ada pekerja terdaftar')
                          : 'Pekerja tidak ditemukan',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else if (viewMode == ManagementViewMode.list)
            SliverPadding(
              padding: EdgeInsets.fromLTRB(16, 4, 16, bottomPad),
              sliver: SliverList.separated(
                itemCount: filtered.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) => _WorkerListCard(
                  worker: filtered[index],
                  onTap: isBusy ? null : () => onWorkerTap(filtered[index]),
                ),
              ),
            )
          else
            SliverPadding(
              padding: EdgeInsets.fromLTRB(16, 4, 16, bottomPad),
              sliver: SliverLayoutBuilder(
                builder: (context, constraints) {
                  final width = constraints.crossAxisExtent;
                  final crossAxisCount = width >= 900
                      ? 4
                      : width >= 620
                      ? 3
                      : 2;
                  return SliverGrid(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: crossAxisCount,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 0.84,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) => _WorkerGridCard(
                        worker: filtered[index],
                        onTap: isBusy
                            ? null
                            : () => onWorkerTap(filtered[index]),
                      ),
                      childCount: filtered.length,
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

class _WorkerAvatar extends StatelessWidget {
  final WorkerDirectoryItem worker;
  final double radius;
  final double borderWidth;

  const _WorkerAvatar({
    required this.worker,
    required this.radius,
    this.borderWidth = 0,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final photoUrl = worker.photoUrl?.trim() ?? '';
    final hasPhoto = photoUrl.isNotEmpty;

    Widget fallback() {
      return Container(
        color: worker.active
            ? colorScheme.primaryContainer
            : colorScheme.surfaceContainerHighest,
        alignment: Alignment.center,
        child: Text(
          worker.initials,
          style: TextStyle(
            fontSize: radius * 0.65,
            fontWeight: FontWeight.w700,
            color: worker.active
                ? colorScheme.onPrimaryContainer
                : colorScheme.onSurfaceVariant,
          ),
        ),
      );
    }

    final size = radius * 2;
    final content = hasPhoto
        ? Image.network(
            photoUrl,
            width: size,
            height: size,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => fallback(),
          )
        : fallback();

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: borderWidth > 0
            ? Border.all(color: Colors.white, width: borderWidth)
            : null,
      ),
      clipBehavior: Clip.antiAlias,
      child: content,
    );
  }
}

class _WorkerListCard extends StatelessWidget {
  final WorkerDirectoryItem worker;
  final VoidCallback? onTap;

  const _WorkerListCard({required this.worker, this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final sortedDivs = worker.divisions.toList()..sort();

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: colorScheme.outlineVariant.withValues(alpha: 0.55),
        ),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        leading: Stack(
          clipBehavior: Clip.none,
          children: [
            _WorkerAvatar(worker: worker, radius: 24),
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: worker.active ? Colors.green : colorScheme.outline,
                  shape: BoxShape.circle,
                  border: Border.all(color: colorScheme.surface, width: 2),
                ),
              ),
            ),
          ],
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                worker.displayTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (worker.isOwner) ...[
              const SizedBox(width: 6),
              _StatusChip(
                label: 'Owner',
                color: colorScheme.tertiaryContainer,
                textColor: colorScheme.onTertiaryContainer,
              ),
            ],
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                [
                  worker.roleLabel,
                  worker.shopOrDivision,
                  if (worker.employeeId.isNotEmpty) worker.employeeId,
                ].join(' • '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                'Divisi: ${sortedDivs.join(', ')}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: onTap,
      ),
    );
  }
}

class _WorkerGridCard extends StatelessWidget {
  final WorkerDirectoryItem worker;
  final VoidCallback? onTap;

  const _WorkerGridCard({required this.worker, this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final bannerUrl = worker.bannerUrl?.trim() ?? '';
    final sortedDivs = worker.divisions.toList()..sort();

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      color: colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: colorScheme.outlineVariant.withValues(alpha: 0.55),
        ),
      ),
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 82,
              child: Stack(
                clipBehavior: Clip.none,
                fit: StackFit.expand,
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: worker.isOwner
                            ? [colorScheme.tertiary, colorScheme.secondary]
                            : [
                                colorScheme.primary,
                                colorScheme.primaryContainer,
                              ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: bannerUrl.isNotEmpty
                        ? Image.network(
                            bannerUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => const SizedBox.shrink(),
                          )
                        : null,
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        worker.active ? 'Aktif' : 'Nonaktif',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 12,
                    bottom: -22,
                    child: _WorkerAvatar(
                      worker: worker,
                      radius: 26,
                      borderWidth: 2.5,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 28, 12, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      worker.displayTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${worker.roleLabel} • ${worker.shopOrDivision}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      'Divisi: ${sortedDivs.join(', ')}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Detail & form pengaturan 1 pekerja (dipakai saat mengetuk kartu pekerja).
class ManagementBody extends StatelessWidget {
  final ManagedUserRecord record;
  final String actorLabel;
  final ManagementWorkerScope activeScope;
  final bool allowMatrixScope;
  final bool isLoading;
  final bool isBusy;
  final bool canRecruitWorker;
  final bool canAssignMatrixDivisions;
  final Set<int>? allowedMatrixDivisions;
  final Set<int> lockedMatrixDivisions;
  final String? matrixDivisionHint;
  final bool canSave;
  final String? errorMessage;
  final GlobalKey<FormState> formKey;
  final TextEditingController uidController;
  final TextEditingController shopIdController;
  final TextEditingController matrixEmployeeIdController;
  final TextEditingController noteController;
  final Future<void> Function() onRefresh;
  final ValueChanged<bool> onMatrixActiveChanged;
  final VoidCallback onAddShopId;
  final ValueChanged<String> onRemoveShopId;
  final ValueChanged<int> onToggleMatrixDivision;
  final void Function(String shopId, int division) onToggleSellerDivision;
  final Set<int>? Function(String shopId)? allowedSellerDivisionsForShop;
  final Set<int> Function(String shopId)? lockedSellerDivisionsForShop;
  final String? Function(String shopId)? sellerDivisionHintForShop;
  final VoidCallback onSave;

  const ManagementBody({
    super.key,
    required this.record,
    required this.actorLabel,
    this.activeScope = ManagementWorkerScope.matrix,
    this.allowMatrixScope = true,
    required this.isLoading,
    required this.isBusy,
    this.canRecruitWorker = false,
    this.canAssignMatrixDivisions = false,
    this.allowedMatrixDivisions,
    this.lockedMatrixDivisions = const <int>{},
    this.matrixDivisionHint,
    this.canSave = true,
    this.errorMessage,
    required this.formKey,
    required this.uidController,
    required this.shopIdController,
    required this.matrixEmployeeIdController,
    required this.noteController,
    required this.onRefresh,
    required this.onMatrixActiveChanged,
    required this.onAddShopId,
    required this.onRemoveShopId,
    required this.onToggleMatrixDivision,
    required this.onToggleSellerDivision,
    this.allowedSellerDivisionsForShop,
    this.lockedSellerDivisionsForShop,
    this.sellerDivisionHintForShop,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final photoUrl = record.photoUrl?.trim() ?? '';
    final bannerUrl = record.bannerUrl?.trim() ?? '';

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          16,
          16,
          16,
          110 + MediaQuery.viewPaddingOf(context).bottom,
        ),
        children: [
          Card(
            elevation: 0,
            clipBehavior: Clip.antiAlias,
            color: colorScheme.surfaceContainerLow,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: BorderSide(
                color: colorScheme.outlineVariant.withValues(alpha: 0.55),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (bannerUrl.isNotEmpty)
                  SizedBox(
                    height: 92,
                    width: double.infinity,
                    child: Image.network(
                      bannerUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      _WorkerAvatar(
                        worker: WorkerDirectoryItem(
                          uid: record.uid,
                          name: record.displayName,
                          email: record.email,
                          photoUrl: photoUrl.isEmpty ? null : photoUrl,
                          active: allowMatrixScope
                              ? record.matrixActive
                              : record.sellerShopIds.isNotEmpty,
                        ),
                        radius: 28,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              record.displayName.isNotEmpty
                                  ? record.displayName
                                  : 'UID: ${record.uid}',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (record.email.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                record.email,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                _StatusChip(
                                  label: actorLabel,
                                  color: colorScheme.primaryContainer,
                                  textColor: colorScheme.onPrimaryContainer,
                                ),
                                _StatusChip(
                                  label: allowMatrixScope
                                      ? (record.isMatrixMember
                                            ? 'Matrix Aktif'
                                            : 'Non-Matrix')
                                      : 'Toko: ${record.sellerShopIds.length} shopId',
                                  color: allowMatrixScope
                                      ? (record.isMatrixMember
                                            ? colorScheme.secondaryContainer
                                            : colorScheme
                                                  .surfaceContainerHighest)
                                      : colorScheme.tertiaryContainer,
                                  textColor: allowMatrixScope
                                      ? (record.isMatrixMember
                                            ? colorScheme.onSecondaryContainer
                                            : colorScheme.onSurfaceVariant)
                                      : colorScheme.onTertiaryContainer,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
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
          const SizedBox(height: 16),
          ManagementForm(
            formKey: formKey,
            record: record,
            activeScope: activeScope,
            allowMatrixScope: allowMatrixScope,
            isBusy: isBusy,
            canRecruitWorker: canRecruitWorker,
            canAssignMatrixDivisions: canAssignMatrixDivisions,
            allowedMatrixDivisions: allowedMatrixDivisions,
            lockedMatrixDivisions: lockedMatrixDivisions,
            matrixDivisionHint: matrixDivisionHint,
            canSave: canSave,
            uidController: uidController,
            shopIdController: shopIdController,
            matrixEmployeeIdController: matrixEmployeeIdController,
            noteController: noteController,
            onMatrixActiveChanged: onMatrixActiveChanged,
            onAddShopId: onAddShopId,
            onRemoveShopId: onRemoveShopId,
            onToggleMatrixDivision: onToggleMatrixDivision,
            onToggleSellerDivision: onToggleSellerDivision,
            allowedSellerDivisionsForShop: allowedSellerDivisionsForShop,
            lockedSellerDivisionsForShop: lockedSellerDivisionsForShop,
            sellerDivisionHintForShop: sellerDivisionHintForShop,
            onSave: onSave,
          ),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String label;
  final Color color;
  final Color textColor;

  const _StatusChip({
    required this.label,
    required this.color,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: textColor,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
