import 'package:flutter/material.dart';

import 'management_data.dart';
import 'management_roles.dart';

class ManagementForm extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final ManagedUserRecord record;
  final ManagementRolePolicy policy;
  final bool isBusy;
  final TextEditingController uidController;
  final TextEditingController shopIdController;
  final TextEditingController matrixEmployeeIdController;
  final TextEditingController noteController;
  final ValueChanged<MatrixManagementRole> onRoleChanged;
  final ValueChanged<SellerApprovalStatus> onStatusChanged;
  final VoidCallback onAddShopId;
  final ValueChanged<String> onRemoveShopId;
  final VoidCallback onApproveSeller;
  final VoidCallback onRejectSeller;
  final VoidCallback onRevokeSeller;
  final VoidCallback onSave;

  const ManagementForm({
    super.key,
    required this.formKey,
    required this.record,
    required this.policy,
    required this.isBusy,
    required this.uidController,
    required this.shopIdController,
    required this.matrixEmployeeIdController,
    required this.noteController,
    required this.onRoleChanged,
    required this.onStatusChanged,
    required this.onAddShopId,
    required this.onRemoveShopId,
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

    return Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (record.looksLikeSellerEmployeeId) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colorScheme.errorContainer.withValues(alpha: 0.65),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: colorScheme.error.withValues(alpha: 0.4)),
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
          TextFormField(
            controller: uidController,
            enabled: !isBusy,
            decoration: deco('UID Target', Icons.fingerprint_rounded),
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'UID wajib diisi' : null,
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<MatrixManagementRole>(
            initialValue: record.matrixRole,
            decoration: deco('Role Matrix', Icons.admin_panel_settings_outlined),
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
          const SizedBox(height: 12),
          DropdownButtonFormField<SellerApprovalStatus>(
            initialValue: record.sellerStatus,
            decoration: deco('Status Approval Seller', Icons.verified_user_outlined),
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
                onPressed: (!isBusy && policy.canApproveSeller) ? onAddShopId : null,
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
          ],
          const SizedBox(height: 12),
          TextFormField(
            controller: noteController,
            enabled: !isBusy,
            maxLines: 2,
            decoration: deco('Catatan Approval', Icons.notes_rounded),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: (!isBusy && policy.canApproveSeller)
                    ? onApproveSeller
                    : null,
                icon: const Icon(Icons.check_circle_outline_rounded, size: 18),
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
          const SizedBox(height: 14),
          SizedBox(
            height: 48,
            child: FilledButton.icon(
              onPressed: isBusy ? null : onSave,
              icon: const Icon(Icons.save_rounded),
              label: Text(isBusy ? 'Menyimpan...' : 'Simpan Kebijakan UID'),
            ),
          ),
        ],
      ),
    );
  }
}
