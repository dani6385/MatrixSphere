import 'package:flutter/material.dart';

import '../data/management_data.dart';
import 'management_form.dart';
import 'management_roles.dart';

class ManagementBody extends StatelessWidget {
  final ManagedUserRecord record;
  final ManagementRolePolicy policy;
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
  final ValueChanged<MatrixManagementRole> onRoleChanged;
  final ValueChanged<bool> onMatrixActiveChanged;
  final ValueChanged<SellerApprovalStatus> onStatusChanged;
  final VoidCallback onAddShopId;
  final ValueChanged<String> onRemoveShopId;
  final ValueChanged<int> onToggleMatrixDivision;
  final void Function(String shopId, int division) onToggleSellerDivision;
  final Set<int>? Function(String shopId)? allowedSellerDivisionsForShop;
  final Set<int> Function(String shopId)? lockedSellerDivisionsForShop;
  final String? Function(String shopId)? sellerDivisionHintForShop;
  final VoidCallback onApproveSeller;
  final VoidCallback onRejectSeller;
  final VoidCallback onRevokeSeller;
  final VoidCallback onSave;

  const ManagementBody({
    super.key,
    required this.record,
    required this.policy,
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
    required this.onRoleChanged,
    required this.onMatrixActiveChanged,
    required this.onStatusChanged,
    required this.onAddShopId,
    required this.onRemoveShopId,
    required this.onToggleMatrixDivision,
    required this.onToggleSellerDivision,
    this.allowedSellerDivisionsForShop,
    this.lockedSellerDivisionsForShop,
    this.sellerDivisionHintForShop,
    required this.onApproveSeller,
    required this.onRejectSeller,
    required this.onRevokeSeller,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          Card(
            elevation: 0,
            color: colorScheme.surfaceContainerLow,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: BorderSide(
                color: colorScheme.outlineVariant.withValues(alpha: 0.55),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(14),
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
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      _StatusChip(
                        label: 'Role: ${policy.actorRole.label}',
                        color: colorScheme.primaryContainer,
                        textColor: colorScheme.onPrimaryContainer,
                      ),
                      _StatusChip(
                        label: record.isMatrixMember
                            ? 'Matrix Aktif'
                            : 'Non-Matrix',
                        color: record.isMatrixMember
                            ? colorScheme.secondaryContainer
                            : colorScheme.surfaceContainerHighest,
                        textColor: record.isMatrixMember
                            ? colorScheme.onSecondaryContainer
                            : colorScheme.onSurfaceVariant,
                      ),
                      _StatusChip(
                        label: 'Seller: ${record.sellerStatus.label}',
                        color: colorScheme.tertiaryContainer,
                        textColor: colorScheme.onTertiaryContainer,
                      ),
                    ],
                  ),
                ],
              ),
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
            policy: policy,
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
            onRoleChanged: onRoleChanged,
            onMatrixActiveChanged: onMatrixActiveChanged,
            onStatusChanged: onStatusChanged,
            onAddShopId: onAddShopId,
            onRemoveShopId: onRemoveShopId,
            onToggleMatrixDivision: onToggleMatrixDivision,
            onToggleSellerDivision: onToggleSellerDivision,
            allowedSellerDivisionsForShop: allowedSellerDivisionsForShop,
            lockedSellerDivisionsForShop: lockedSellerDivisionsForShop,
            sellerDivisionHintForShop: sellerDivisionHintForShop,
            onApproveSeller: onApproveSeller,
            onRejectSeller: onRejectSeller,
            onRevokeSeller: onRevokeSeller,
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
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: textColor,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
