import 'package:flutter/material.dart';
import 'package:matrix_sphere/navigations/division_access.dart';

import '../data/management_data.dart';
import 'management_roles.dart';

const Map<int, String> _sellerDivisionShortLabels = <int, String>{
  1: '1 - Umum',
  2: '2 - Absensi',
  3: '3 - Chat',
  4: '4 - Notifikasi',
  5: '5 - Lihat Produk',
  6: '6 - Kelola Produk',
  7: '7 - Lihat Order',
  8: '8 - Proses Order',
  9: '9 - Kasir/POS',
  10: '10 - Lihat Keuangan',
  11: '11 - Kelola Keuangan',
  12: '12 - Streaming',
  13: '13 - Staff',
  14: '14 - Voucher',
  15: '15 - Pelanggan',
  16: '16 - Pantau Chat',
  17: '17 - Auditor',
  18: '18 - Manager',
  19: '19 - Owner',
  20: '20 - Super Admin',
};

enum ManagementWorkerScope {
  matrix('Pekerja Matrix'),
  seller('Pekerja Seller (shopId)');

  final String label;
  const ManagementWorkerScope(this.label);
}

class ManagementForm extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final ManagedUserRecord record;
  final ManagementRolePolicy policy;
  final ManagementWorkerScope activeScope;
  final bool allowMatrixScope;
  final ValueChanged<ManagementWorkerScope>? onScopeChanged;
  final bool isBusy;
  final TextEditingController uidController;
  final TextEditingController shopIdController;
  final TextEditingController matrixEmployeeIdController;
  final TextEditingController noteController;
  final ValueChanged<MatrixManagementRole> onRoleChanged;
  final ValueChanged<bool> onMatrixActiveChanged;
  final ValueChanged<SellerApprovalStatus> onStatusChanged;
  final VoidCallback onAddShopId;
  final ValueChanged<String> onRemoveShopId;
  final ValueChanged<int> onToggleMatrixDivision;
  final void Function(String shopId, int division) onToggleSellerDivision;
  final Set<int>? Function(String shopId)? allowedSellerDivisionsForShop;
  final Set<int> Function(String shopId)? lockedSellerDivisionsForShop;
  final VoidCallback onApproveSeller;
  final VoidCallback onRejectSeller;
  final VoidCallback onRevokeSeller;
  final VoidCallback onSave;

  const ManagementForm({
    super.key,
    required this.formKey,
    required this.record,
    required this.policy,
    this.activeScope = ManagementWorkerScope.matrix,
    this.allowMatrixScope = true,
    this.onScopeChanged,
    required this.isBusy,
    required this.uidController,
    required this.shopIdController,
    required this.matrixEmployeeIdController,
    required this.noteController,
    required this.onRoleChanged,
    required this.onMatrixActiveChanged,
    required this.onStatusChanged,
    required this.onAddShopId,
    required this.onRemoveShopId,
    required this.onToggleMatrixDivision,
    required this.onToggleSellerDivision,
    this.allowedSellerDivisionsForShop,
    this.lockedSellerDivisionsForShop,
    required this.onApproveSeller,
    required this.onRejectSeller,
    required this.onRevokeSeller,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    InputDecoration deco(String label, IconData icon, {String? hint}) {
      return InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon, size: 20),
        filled: true,
        fillColor: colorScheme.surfaceContainerLow,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: colorScheme.outlineVariant.withValues(alpha: 0.6),
          ),
        ),
      );
    }

    final effectiveScope = allowMatrixScope
        ? activeScope
        : ManagementWorkerScope.seller;
    final isMatrixScope = effectiveScope == ManagementWorkerScope.matrix;

    return Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            controller: uidController,
            enabled: !isBusy,
            decoration: deco('UID Target', Icons.fingerprint_rounded),
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'UID wajib diisi' : null,
          ),
          const SizedBox(height: 14),
          if (allowMatrixScope) ...[
            SegmentedButton<ManagementWorkerScope>(
              segments: const [
                ButtonSegment<ManagementWorkerScope>(
                  value: ManagementWorkerScope.matrix,
                  icon: Icon(Icons.hub_outlined, size: 18),
                  label: Text('Pekerja Matrix'),
                ),
                ButtonSegment<ManagementWorkerScope>(
                  value: ManagementWorkerScope.seller,
                  icon: Icon(Icons.storefront_outlined, size: 18),
                  label: Text('Seller (shopId)'),
                ),
              ],
              selected: <ManagementWorkerScope>{effectiveScope},
              onSelectionChanged: isBusy
                  ? null
                  : (selection) {
                      if (selection.isNotEmpty) {
                        onScopeChanged?.call(selection.first);
                      }
                    },
            ),
            const SizedBox(height: 14),
          ],

          // ====================== PEKERJA MATRIX ======================
          if (isMatrixScope) ...[
            _ScopeSectionHeader(
              icon: Icons.hub_rounded,
              title: 'Pengaturan Pekerja Matrix',
              subtitle:
                  'Disimpan ke uid_access (matrix*) dan matrix/employees tanpa mengubah akses shopId Seller.',
              color: colorScheme.primary,
            ),
            const SizedBox(height: 10),
            if (record.looksLikeSellerEmployeeId) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colorScheme.errorContainer.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: colorScheme.error.withValues(alpha: 0.4),
                  ),
                ),
                child: Text(
                  'ID pekerja Seller (EMP_... / SELLER_SPHERE) diblokir dari sesi MatrixSphere oleh role guard.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onErrorContainer,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
            DropdownButtonFormField<MatrixManagementRole>(
              initialValue: record.matrixRole,
              decoration: deco(
                'Role Matrix',
                Icons.admin_panel_settings_outlined,
              ),
              items: MatrixManagementRole.values
                  .map(
                    (r) => DropdownMenuItem(value: r, child: Text(r.label)),
                  )
                  .toList(),
              onChanged: (!isBusy && policy.canEditMatrixMembership)
                  ? (v) {
                      if (v != null) onRoleChanged(v);
                    }
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: matrixEmployeeIdController,
              enabled: !isBusy && policy.canEditMatrixMembership,
              decoration: deco(
                'Matrix Employee ID',
                Icons.badge_outlined,
                hint: 'Kosongkan untuk akun seller murni',
              ),
            ),
            const SizedBox(height: 10),
            Card(
              elevation: 0,
              margin: EdgeInsets.zero,
              color: colorScheme.surfaceContainerLow,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(
                  color: colorScheme.outlineVariant.withValues(alpha: 0.6),
                ),
              ),
              child: SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 14),
                title: const Text(
                  'Status Pekerja Matrix (matrixActive)',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  record.matrixActive
                      ? 'Aktif — divisi Matrix dapat digunakan'
                      : 'Nonaktif — akses divisi Matrix dimatikan',
                  style: const TextStyle(fontSize: 12),
                ),
                value: record.matrixActive,
                onChanged: (!isBusy && policy.canEditMatrixMembership)
                    ? onMatrixActiveChanged
                    : null,
              ),
            ),
            const SizedBox(height: 12),
            _DivisionPickerCard(
              title: 'Divisi Matrix (uid_access/divisions)',
              selected: record.matrixDivisions,
              enabled: !isBusy && policy.canEditMatrixMembership,
              labels: DivisionAccess.labels,
              compact: false,
              warningText:
                  record.matrixDivisions.isNotEmpty &&
                      record.matrixDivisions.length < minRequiredDivisionsPerUid
                  ? 'Minimal $minRequiredDivisionsPerUid divisi unik agar akses Matrix aktif.'
                  : null,
              onToggle: onToggleMatrixDivision,
            ),
          ] else ...[
            // ==================== PEKERJA SELLER (shopId) ====================
            _ScopeSectionHeader(
              icon: Icons.storefront_rounded,
              title: 'Pengaturan Pekerja Seller (shopId)',
              subtitle:
                  'Disimpan ke uid_access (sellerShops/sellerDivisions) dan approvals/users tanpa mengubah akses Matrix.',
              color: colorScheme.tertiary,
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<SellerApprovalStatus>(
              initialValue: record.sellerStatus,
              decoration: deco(
                'Status Approval Seller',
                Icons.verified_user_outlined,
              ),
              items: SellerApprovalStatus.values
                  .map(
                    (s) => DropdownMenuItem(value: s, child: Text(s.label)),
                  )
                  .toList(),
              onChanged: (!isBusy && policy.canApproveSeller)
                  ? (v) {
                      if (v != null) onStatusChanged(v);
                    }
                  : null,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: shopIdController,
                    enabled: !isBusy && policy.canApproveSeller,
                    decoration: deco(
                      'Shop ID Seller',
                      Icons.storefront_outlined,
                      hint: 'Contoh: SHOP_001',
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                FilledButton.tonal(
                  onPressed: (!isBusy && policy.canApproveSeller)
                      ? onAddShopId
                      : null,
                  child: const Text('Tambah'),
                ),
              ],
            ),
            if (record.sellerShopIds.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final shopId in record.sellerShopIds)
                    InputChip(
                      label: Text(shopId),
                      onDeleted: (!isBusy && policy.canRevokeSeller)
                          ? () => onRemoveShopId(shopId)
                          : null,
                    ),
                ],
              ),
              const SizedBox(height: 12),
              for (final shopId in record.sellerShopIds) ...[
                Builder(
                  builder: (context) {
                    final selected =
                        record.sellerDivisionsByShop[shopId] ?? const <int>{};
                    final allowedDivs = allowedSellerDivisionsForShop?.call(
                      shopId,
                    );
                    final lockedDivs =
                        lockedSellerDivisionsForShop?.call(shopId) ??
                        const <int>{};
                    final hasBypass =
                        selected.contains(17) ||
                        selected.contains(18) ||
                        selected.contains(19) ||
                        selected.contains(20);
                    final warn =
                        selected.isNotEmpty &&
                        !hasBypass &&
                        selected.length < minRequiredDivisionsPerUid;
                    final ruleHint = allowedDivs == null
                        ? null
                        : 'Divisi yang boleh diatur: '
                              '${(allowedDivs.toList()..sort()).join(', ')}'
                              '${lockedDivs.isNotEmpty ? ' • Terkunci: ${(lockedDivs.toList()..sort()).join(', ')}' : ''}';
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _DivisionPickerCard(
                        title: 'Divisi Seller • $shopId',
                        selected: selected,
                        enabled: !isBusy && policy.canApproveSeller,
                        allowedDivisions: allowedDivs,
                        lockedDivisions: lockedDivs,
                        labels: _sellerDivisionShortLabels,
                        compact: true,
                        helperText: ruleHint,
                        warningText: warn
                            ? 'Minimal $minRequiredDivisionsPerUid divisi unik '
                                '(kecuali divisi 17, 18, 19, atau 20).'
                            : null,
                        onToggle: (div) => onToggleSellerDivision(shopId, div),
                      ),
                    );
                  },
                ),
              ],
            ],
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  onPressed: (!isBusy && policy.canApproveSeller)
                      ? onApproveSeller
                      : null,
                  icon: const Icon(
                    Icons.check_circle_outline_rounded,
                    size: 18,
                  ),
                  label: const Text('Approve Seller'),
                ),
                OutlinedButton.icon(
                  onPressed: (!isBusy && policy.canApproveSeller)
                      ? onRejectSeller
                      : null,
                  icon: const Icon(Icons.cancel_outlined, size: 18),
                  label: const Text('Reject'),
                ),
                OutlinedButton.icon(
                  onPressed: (!isBusy && policy.canRevokeSeller)
                      ? onRevokeSeller
                      : null,
                  icon: const Icon(Icons.block_rounded, size: 18),
                  label: const Text('Revoke Akses'),
                ),
              ],
            ),
          ],

          const SizedBox(height: 14),
          TextFormField(
            controller: noteController,
            enabled: !isBusy,
            maxLines: 2,
            decoration: deco(
              isMatrixScope ? 'Catatan Pekerja Matrix' : 'Catatan Approval Seller',
              Icons.notes_rounded,
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 48,
            child: FilledButton.icon(
              onPressed: isBusy ? null : onSave,
              icon: const Icon(Icons.save_rounded),
              label: Text(
                isBusy
                    ? 'Menyimpan...'
                    : (isMatrixScope
                          ? 'Simpan Pekerja Matrix'
                          : 'Simpan Pekerja Seller'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ScopeSectionHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;

  const _ScopeSectionHeader({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DivisionPickerCard extends StatelessWidget {
  final String title;
  final Set<int> selected;
  final bool enabled;
  final Set<int>? allowedDivisions;
  final Set<int> lockedDivisions;
  final Map<int, String> labels;
  final bool compact;
  final String? helperText;
  final String? warningText;
  final ValueChanged<int> onToggle;

  const _DivisionPickerCard({
    required this.title,
    required this.selected,
    required this.enabled,
    this.allowedDivisions,
    this.lockedDivisions = const <int>{},
    required this.labels,
    required this.compact,
    this.helperText,
    required this.warningText,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final sorted = selected.toList()..sort();

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: scheme.outlineVariant.withValues(alpha: 0.6),
        ),
      ),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
        childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
        shape: const Border(),
        collapsedShape: const Border(),
        title: Text(
          title,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        subtitle: Text(
          sorted.isEmpty
              ? 'Belum diatur (Divisi 1 otomatis ditambahkan saat memilih divisi 2–20)'
              : 'Dipilih (${sorted.length}): ${sorted.join(', ')} • Divisi 1 wajib aktif untuk 2–20',
          style: theme.textTheme.bodySmall?.copyWith(
            color: warningText != null ? scheme.error : scheme.onSurfaceVariant,
          ),
        ),
        children: [
          if (helperText != null && helperText!.trim().isNotEmpty) ...[
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                helperText!,
                style: TextStyle(
                  fontSize: 11.5,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(height: 6),
          ],
          if (warningText != null) ...[
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                warningText!,
                style: TextStyle(
                  fontSize: 12,
                  color: scheme.error,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
          Align(
            alignment: Alignment.centerLeft,
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (int div = 1; div <= 20; div++)
                  FilterChip(
                    visualDensity: VisualDensity.compact,
                    label: Text(
                      compact ? (labels[div] ?? '$div') : 'D$div',
                      style: const TextStyle(fontSize: 11.5),
                    ),
                    tooltip: labels[div] ?? 'Divisi $div',
                    selected: selected.contains(div),
                    onSelected:
                        (enabled &&
                            !lockedDivisions.contains(div) &&
                            (allowedDivisions == null ||
                                allowedDivisions!.contains(div)))
                        ? (_) => onToggle(div)
                        : null,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
