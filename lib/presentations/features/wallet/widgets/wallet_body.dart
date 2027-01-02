import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_core/shared_core.dart';

import '../data/coin_service.dart';
import '../data/wallet_data.dart';

class WalletBody extends StatelessWidget {
  final WalletData wallet;
  final UserCoinSnapshot coinSnapshot;
  final bool obscureBalance;
  final int? selectedPresetAmount;
  final bool showCustomAmountField;
  final FocusNode? customAmountFocusNode;
  final int effectiveAmount;
  final WalletPaymentMethod selectedMethod;
  final TextEditingController customAmountController;
  final TextEditingController noteController;
  final bool isSubmitting;
  final bool isUploadingProof;
  final String? formError;
  final bool canTopup;
  final String? activeProofRequestId;
  final Uint8List? proofBytes;
  final String? proofFileName;
  final VoidCallback? onPickProofGallery;
  final VoidCallback? onPickProofCamera;
  final VoidCallback? onRemoveProof;
  final ValueChanged<String>? onSelectProofRequest;
  final VoidCallback? onSubmitProof;
  final VoidCallback? onOpenVerification;
  final VoidCallback onToggleObscureBalance;
  final ValueChanged<int> onSelectPreset;
  final VoidCallback? onSelectCustomAmount;
  final ValueChanged<String> onCustomAmountChanged;
  final ValueChanged<WalletPaymentMethod> onSelectMethod;
  final VoidCallback onSubmitTopup;
  final Future<void> Function() onRefresh;

  const WalletBody({
    super.key,
    required this.wallet,
    this.coinSnapshot = const UserCoinSnapshot(),
    required this.obscureBalance,
    required this.selectedPresetAmount,
    this.showCustomAmountField = false,
    this.customAmountFocusNode,
    required this.effectiveAmount,
    required this.selectedMethod,
    required this.customAmountController,
    required this.noteController,
    required this.isSubmitting,
    this.isUploadingProof = false,
    this.formError,
    this.canTopup = false,
    this.activeProofRequestId,
    this.proofBytes,
    this.proofFileName,
    this.onPickProofGallery,
    this.onPickProofCamera,
    this.onRemoveProof,
    this.onSelectProofRequest,
    this.onSubmitProof,
    this.onOpenVerification,
    required this.onToggleObscureBalance,
    required this.onSelectPreset,
    this.onSelectCustomAmount,
    required this.onCustomAmountChanged,
    required this.onSelectMethod,
    required this.onSubmitTopup,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final adminFee = selectedMethod.adminFee;
    final totalPay = effectiveAmount > 0 ? effectiveAmount + adminFee : 0;

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 36),
        children: [
          _BalanceHeroCard(
            wallet: wallet,
            coinBalance: coinSnapshot.balance,
            obscureBalance: obscureBalance,
            onToggleObscure: onToggleObscureBalance,
          ),
          const SizedBox(height: 20),

          // ========================== MENU TOP UP ==========================
          if (onOpenVerification != null) ...[
            Card(
              elevation: 0,
              margin: const EdgeInsets.only(bottom: 12),
              color: colorScheme.primaryContainer.withValues(alpha: 0.45),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(
                  color: colorScheme.primary.withValues(alpha: 0.4),
                ),
              ),
              child: ListTile(
                leading: Icon(
                  Icons.fact_check_outlined,
                  color: colorScheme.primary,
                ),
                title: const Text(
                  'Verifikasi Top Up (Divisi Keuangan)',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                ),
                subtitle: const Text(
                  'Cek bukti transfer bank & eksekusi penambahan saldo user',
                  style: TextStyle(fontSize: 11),
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: onOpenVerification,
              ),
            ),
          ],
          if (!canTopup)
            Card(
              elevation: 0,
              margin: EdgeInsets.zero,
              color: colorScheme.secondaryContainer.withValues(alpha: 0.45),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(
                  color: colorScheme.outlineVariant.withValues(alpha: 0.5),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      color: colorScheme.onSecondaryContainer,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Mode baca-saja. Pengajuan top up saldo hanya dapat '
                        'dilakukan melalui aplikasi Shop Sphere.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSecondaryContainer,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            )
          else ...[
            Text(
              'Top Up Saldo',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Pengajuan top up akan tercatat sebagai menunggu verifikasi sebelum saldo UID bertambah.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),

            Card(
              elevation: 0,
              margin: EdgeInsets.zero,
              color: colorScheme.surfaceContainerLow,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: BorderSide(
                  color: colorScheme.outlineVariant.withValues(alpha: 0.55),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Pilih Nominal Cepat',
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final amount in WalletData.presetAmounts)
                          ChoiceChip(
                            label: Text(WalletData.formatRupiah(amount)),
                            selected:
                                !showCustomAmountField &&
                                selectedPresetAmount == amount,
                            onSelected: isSubmitting
                                ? null
                                : (_) => onSelectPreset(amount),
                          ),
                        ChoiceChip(
                          avatar: const Icon(Icons.edit_outlined, size: 16),
                          label: const Text('Nominal Lain'),
                          selected: showCustomAmountField,
                          onSelected: isSubmitting || onSelectCustomAmount == null
                              ? null
                              : (_) => onSelectCustomAmount!(),
                        ),
                      ],
                    ),
                    if (showCustomAmountField) ...[
                      const SizedBox(height: 14),
                      TextField(
                        controller: customAmountController,
                        focusNode: customAmountFocusNode,
                        enabled: !isSubmitting,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        onChanged: onCustomAmountChanged,
                        decoration: InputDecoration(
                          labelText: 'Masukkan Nominal Lain (Rp)',
                          hintText:
                              'Min. ${WalletData.formatRupiah(WalletData.minTopupAmount)}',
                          prefixIcon: const Icon(Icons.payments_outlined),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    Text(
                      'Metode Pembayaran',
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    for (final method in WalletPaymentMethod.values)
                      _PaymentMethodTile(
                        method: method,
                        selected: selectedMethod == method,
                        enabled: !isSubmitting,
                        onTap: () => onSelectMethod(method),
                      ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: noteController,
                      enabled: !isSubmitting,
                      textInputAction: TextInputAction.done,
                      decoration: InputDecoration(
                        labelText: 'Catatan / Nama Pengirim (Opsional)',
                        hintText: 'Contoh: Transfer dari BCA a.n. Budi',
                        prefixIcon: const Icon(Icons.notes_rounded),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerHighest.withValues(
                          alpha: 0.45,
                        ),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        children: [
                          _SummaryRow(
                            label: 'Nominal Top Up',
                            value: effectiveAmount > 0
                                ? WalletData.formatRupiah(effectiveAmount)
                                : '-',
                          ),
                          const SizedBox(height: 6),
                          _SummaryRow(
                            label: 'Biaya Admin',
                            value: adminFee == 0
                                ? 'Gratis'
                                : WalletData.formatRupiah(adminFee),
                          ),
                          const Divider(height: 18),
                          _SummaryRow(
                            label: 'Total Pembayaran',
                            value: totalPay > 0
                                ? WalletData.formatRupiah(totalPay)
                                : '-',
                            highlight: true,
                          ),
                        ],
                      ),
                    ),
                    if (formError != null && formError!.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Text(
                        formError!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.error,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    SizedBox(
                      height: 48,
                      child: FilledButton.icon(
                        onPressed: isSubmitting ? null : onSubmitTopup,
                        icon: isSubmitting
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.add_card_rounded),
                        label: Text(
                          isSubmitting ? 'Memproses Top Up...' : 'Top Up',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Langkah 2: Kirim Bukti Transfer untuk pengajuan pending tanpa bukti
            if (activeProofRequestId != null) ...[
              const SizedBox(height: 16),
              Builder(
                builder: (_) {
                  WalletTransactionItem? target;
                  for (final req in wallet.topupRequests) {
                    if (req.id == activeProofRequestId) {
                      target = req;
                      break;
                    }
                  }
                  if (target == null) return const SizedBox.shrink();

                  return Card(
                    elevation: 0,
                    margin: EdgeInsets.zero,
                    color: Colors.orange.withValues(alpha: 0.08),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                      side: BorderSide(
                        color: Colors.orange.shade700.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.upload_file_rounded,
                                color: Colors.orange.shade800,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Kirim Bukti Transfer',
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Silakan transfer ${WalletData.formatRupiah(target.amount)} '
                            'melalui ${target.methodLabel ?? 'Transfer Bank'}, '
                            'lalu kirimkan foto/screenshot bukti transfer di bawah ini.',
                            style: theme.textTheme.bodySmall,
                          ),
                          const SizedBox(height: 10),
                          if (proofBytes != null) ...[
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: Image.memory(
                                proofBytes!,
                                height: 160,
                                width: double.infinity,
                                fit: BoxFit.cover,
                              ),
                            ),
                            if (proofFileName != null) ...[
                              const SizedBox(height: 4),
                              Text(
                                proofFileName!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                            const SizedBox(height: 8),
                          ],
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: isUploadingProof
                                      ? null
                                      : onPickProofGallery,
                                  icon: const Icon(
                                    Icons.photo_library_outlined,
                                    size: 18,
                                  ),
                                  label: Text(
                                    proofBytes != null
                                        ? 'Ganti Galeri'
                                        : 'Pilih Galeri',
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: isUploadingProof
                                      ? null
                                      : onPickProofCamera,
                                  icon: const Icon(
                                    Icons.photo_camera_outlined,
                                    size: 18,
                                  ),
                                  label: const Text('Kamera'),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          FilledButton.icon(
                            onPressed: (proofBytes != null && !isUploadingProof)
                                ? onSubmitProof
                                : null,
                            icon: isUploadingProof
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.send_rounded, size: 18),
                            label: Text(
                              isUploadingProof
                                  ? 'Mengirim Bukti...'
                                  : 'Kirim Bukti Transfer',
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
          ],

          // ==================== RIWAYAT PENGAJUAN TOP UP ====================
          const SizedBox(height: 24),
          Text(
            'Pengajuan Top Up',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          if (wallet.topupRequests.isEmpty)
            const _EmptyHistoryCard(
              icon: Icons.receipt_long_outlined,
              message: 'Belum ada pengajuan top up.',
            )
          else
            _HistoryCard(
              items: wallet.topupRequests,
              currency: wallet.currency,
              onSelectProofRequest: canTopup ? onSelectProofRequest : null,
            ),

          // ====================== RIWAYAT MUTASI SALDO ======================
          const SizedBox(height: 24),
          Text(
            'Riwayat Mutasi Saldo',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          if (wallet.transactions.isEmpty)
            const _EmptyHistoryCard(
              icon: Icons.history_rounded,
              message: 'Belum ada riwayat mutasi saldo.',
            )
          else
            _HistoryCard(
              items: wallet.transactions,
              currency: wallet.currency,
            ),

          // ====================== RIWAYAT PEROLEHAN KOIN ======================
          if (coinSnapshot.balance > 0 || coinSnapshot.history.isNotEmpty) ...[
            const SizedBox(height: 24),
            Text(
              'Riwayat Koin Iklan (${CurrencyFormatter.formatNumber(coinSnapshot.balance)} Koin)',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            if (coinSnapshot.history.isEmpty)
              const _EmptyHistoryCard(
                icon: Icons.monetization_on_outlined,
                message: 'Belum ada riwayat perolehan koin.',
              )
            else
              Card(
                elevation: 0,
                margin: EdgeInsets.zero,
                color: colorScheme.surfaceContainerLow,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                  side: BorderSide(
                    color: colorScheme.outlineVariant.withValues(alpha: 0.55),
                  ),
                ),
                child: Column(
                  children: [
                    for (int i = 0; i < coinSnapshot.history.length; i++) ...[
                      Builder(
                        builder: (_) {
                          final item = coinSnapshot.history[i];
                          final dt = DateFormatter.fromTimestampMs(
                            item.createdAtMs,
                          );
                          return ListTile(
                            dense: true,
                            leading: Icon(
                              Icons.monetization_on_rounded,
                              color: Colors.amber.shade800,
                            ),
                            title: Text(
                              item.adTitle,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text(
                              dt != null
                                  ? DateFormatter.formatDateTime(dt)
                                  : item.dateKey,
                              style: const TextStyle(fontSize: 11),
                            ),
                            trailing: Text(
                              '+${item.coins} Koin',
                              style: TextStyle(
                                color: Colors.green.shade700,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          );
                        },
                      ),
                      if (i < coinSnapshot.history.length - 1)
                        const Divider(height: 1, indent: 56),
                    ],
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _BalanceHeroCard extends StatelessWidget {
  final WalletData wallet;
  final int coinBalance;
  final bool obscureBalance;
  final VoidCallback onToggleObscure;

  const _BalanceHeroCard({
    required this.wallet,
    this.coinBalance = 0,
    required this.obscureBalance,
    required this.onToggleObscure,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final updatedLabel = WalletData.formatTimestamp(wallet.updatedAtMs);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [colorScheme.primary, colorScheme.tertiary],
        ),
        boxShadow: [
          BoxShadow(
            color: colorScheme.primary.withValues(alpha: 0.24),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.account_balance_wallet_rounded,
                  color: Colors.white,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Saldo UID Aktif',
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: Colors.white.withValues(alpha: 0.92),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              IconButton(
                tooltip: obscureBalance
                    ? 'Tampilkan saldo'
                    : 'Sembunyikan saldo',
                icon: Icon(
                  obscureBalance
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: Colors.white,
                ),
                onPressed: onToggleObscure,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            obscureBalance
                ? 'Rp •••••••'
                : WalletData.formatRupiah(
                    wallet.balance,
                    currency: wallet.currency,
                  ),
            style: theme.textTheme.headlineMedium?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(
                Icons.verified_user_outlined,
                size: 14,
                color: Colors.white.withValues(alpha: 0.85),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  updatedLabel == '-'
                      ? 'Saldo dikelola & diverifikasi sistem'
                      : 'Diperbarui: $updatedLabel',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: Colors.white.withValues(alpha: 0.85),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.amber.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.monetization_on_rounded,
                      color: Colors.amberAccent,
                      size: 14,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${CurrencyFormatter.formatNumber(coinBalance)} Koin',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  wallet.currency,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PaymentMethodTile extends StatelessWidget {
  final WalletPaymentMethod method;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  const _PaymentMethodTile({
    required this.method,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: enabled ? onTap : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            color: selected
                ? colorScheme.primaryContainer.withValues(alpha: 0.55)
                : colorScheme.surface,
            border: Border.all(
              color: selected
                  ? colorScheme.primary
                  : colorScheme.outlineVariant.withValues(alpha: 0.55),
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(
                method.icon,
                color: selected
                    ? colorScheme.primary
                    : colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      method.label,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      method.subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                method.adminFee == 0
                    ? 'Gratis'
                    : '+${WalletData.formatRupiah(method.adminFee)}',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: method.adminFee == 0
                      ? Colors.green.shade700
                      : colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final bool highlight;

  const _SummaryRow({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: highlight
                ? theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  )
                : theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
          ),
        ),
        Text(
          value,
          style: highlight
              ? theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: theme.colorScheme.primary,
                )
              : theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
        ),
      ],
    );
  }
}

class _HistoryCard extends StatelessWidget {
  final List<WalletTransactionItem> items;
  final String currency;
  final ValueChanged<String>? onSelectProofRequest;

  const _HistoryCard({
    required this.items,
    required this.currency,
    this.onSelectProofRequest,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: colorScheme.outlineVariant.withValues(alpha: 0.55),
        ),
      ),
      child: Column(
        children: [
          for (int i = 0; i < items.length; i++) ...[
            Builder(
              builder: (_) {
                final item = items[i];
                final badgeColor = WalletData.statusColor(
                  item.status,
                  colorScheme,
                );
                final prefix = item.isCredit ? '+' : '-';
                final amountColor = item.isCredit
                    ? Colors.green.shade700
                    : colorScheme.error;

                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: amountColor.withValues(alpha: 0.12),
                    child: Icon(
                      item.isCredit
                          ? Icons.south_west_rounded
                          : Icons.north_east_rounded,
                      size: 18,
                      color: amountColor,
                    ),
                  ),
                  title: Text(
                    item.description,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        WalletData.formatTimestamp(item.createdAtMs),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      if (item.processNote != null)
                        Text(
                          item.processNote!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: badgeColor,
                          ),
                        ),
                    ],
                  ),
                  onTap: item.proofUrl != null
                      ? () => showDialog<void>(
                          context: context,
                          builder: (ctx) => Dialog(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                AppBar(
                                  title: const Text('Bukti Transfer'),
                                  automaticallyImplyLeading: false,
                                  actions: [
                                    IconButton(
                                      icon: const Icon(Icons.close),
                                      onPressed: () => Navigator.of(ctx).pop(),
                                    ),
                                  ],
                                ),
                                InteractiveViewer(
                                  child: Image.network(
                                    item.proofUrl!,
                                    fit: BoxFit.contain,
                                    errorBuilder: (_, _, _) => const Padding(
                                      padding: EdgeInsets.all(24),
                                      child: Text('Gagal memuat gambar bukti.'),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      : (item.isTopupRequest &&
                            item.status == 'pending' &&
                            onSelectProofRequest != null)
                      ? () => onSelectProofRequest!(item.id)
                      : null,
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '$prefix${WalletData.formatRupiah(item.amount, currency: currency)}',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: amountColor,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item.isTopupRequest &&
                                item.status == 'pending' &&
                                item.proofUrl == null
                            ? 'Perlu Bukti'
                            : WalletData.statusLabel(item.status),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: badgeColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
            if (i < items.length - 1)
              Divider(
                height: 1,
                indent: 68,
                color: colorScheme.outlineVariant.withValues(alpha: 0.4),
              ),
          ],
        ],
      ),
    );
  }
}

class _EmptyHistoryCard extends StatelessWidget {
  final IconData icon;
  final String message;

  const _EmptyHistoryCard({required this.icon, required this.message});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: colorScheme.outlineVariant.withValues(alpha: 0.45),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        child: Row(
          children: [
            Icon(icon, color: colorScheme.onSurfaceVariant),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
