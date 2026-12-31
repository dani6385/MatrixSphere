import 'package:client_connectivity/presentations/screens/topup/data/topup_data.dart';
import 'package:flutter/material.dart';

class TopupBody extends StatelessWidget {
  const TopupBody({
    super.key,
    required this.packages,
    required this.selectedPackageId,
    required this.selectedMethod,
    required this.customAmountController,
    required this.voucherController,
    required this.isSubmitting,
    required this.onSelectPackage,
    required this.onSelectMethod,
    required this.onCustomAmountChanged,
    required this.onSubmitTopup,
    this.onRefresh,
  });

  final List<TopupPackage> packages;
  final String? selectedPackageId;
  final TopupPaymentMethod selectedMethod;
  final TextEditingController customAmountController;
  final TextEditingController voucherController;
  final bool isSubmitting;
  final ValueChanged<TopupPackage> onSelectPackage;
  final ValueChanged<TopupPaymentMethod> onSelectMethod;
  final ValueChanged<String> onCustomAmountChanged;
  final VoidCallback onSubmitTopup;
  final Future<void> Function()? onRefresh;

  int get _effectiveAmount {
    final custom = int.tryParse(
      customAmountController.text.replaceAll(RegExp(r'[^0-9]'), ''),
    );
    if (custom != null && custom > 0) return custom;
    for (final p in packages) {
      if (p.id == selectedPackageId) return p.amountIdr;
    }
    return packages.isNotEmpty ? packages.first.amountIdr : 0;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final adminFee = selectedMethod == TopupPaymentMethod.voucherMikrotik ? 0 : 1500;
    final totalPay = selectedMethod == TopupPaymentMethod.voucherMikrotik
        ? 0
        : _effectiveAmount + adminFee;

    final list = ListView(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        110 + MediaQuery.viewPaddingOf(context).bottom,
      ),
      children: [
        Text(
          'Pilih Paket / Nominal',
          style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 10),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: packages.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.35,
          ),
          itemBuilder: (context, index) {
            final pkg = packages[index];
            final selected = pkg.id == selectedPackageId &&
                customAmountController.text.trim().isEmpty;

            return InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => onSelectPackage(pkg),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  color: selected
                      ? theme.colorScheme.primaryContainer
                      : theme.colorScheme.surfaceContainerLow,
                  border: Border.all(
                    color: selected
                        ? theme.colorScheme.primary
                        : theme.colorScheme.outlineVariant,
                    width: selected ? 1.8 : 1,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            pkg.title,
                            style: theme.textTheme.labelLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (pkg.isPopular)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primary,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              'Populer',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.onPrimary,
                              ),
                            ),
                          ),
                      ],
                    ),
                    Text(
                      formatRupiah(pkg.amountIdr),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      pkg.bonusLabel != null
                          ? '${pkg.quotaLabel} • ${pkg.validityLabel} • ${pkg.bonusLabel}'
                          : '${pkg.quotaLabel} • ${pkg.validityLabel}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 14),

        TextField(
          controller: customAmountController,
          keyboardType: TextInputType.number,
          onChanged: onCustomAmountChanged,
          decoration: InputDecoration(
            labelText: 'Nominal Kustom (opsional)',
            hintText: 'Contoh: 75000',
            prefixIcon: const Icon(Icons.payments_outlined),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
        const SizedBox(height: 20),

        Text(
          'Metode Pembayaran',
          style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        ...TopupPaymentMethod.values.map((method) {
          final isSelected = method == selectedMethod;
          return Card(
            elevation: 0,
            margin: const EdgeInsets.only(bottom: 8),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(
                color: isSelected
                    ? theme.colorScheme.primary
                    : theme.colorScheme.outlineVariant,
                width: isSelected ? 1.5 : 1,
              ),
            ),
            child: RadioListTile<TopupPaymentMethod>(
              value: method,
              // ignore: deprecated_member_use
              groupValue: selectedMethod,
              // ignore: deprecated_member_use
              onChanged: (v) {
                if (v != null) onSelectMethod(v);
              },
              secondary: Icon(paymentMethodIcon(method)),
              title: Text(paymentMethodLabel(method)),
            ),
          );
        }),

        if (selectedMethod == TopupPaymentMethod.voucherMikrotik) ...[
          const SizedBox(height: 6),
          TextField(
            controller: voucherController,
            textCapitalization: TextCapitalization.characters,
            decoration: InputDecoration(
              labelText: 'Kode Voucher MikroTik',
              hintText: 'Contoh: RO-2026-XYZ',
              prefixIcon: const Icon(Icons.confirmation_number_outlined),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
        ],

        const SizedBox(height: 18),
        Card(
          elevation: 0,
          color: theme.colorScheme.surfaceContainerLow,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: theme.colorScheme.outlineVariant),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                _SummaryLine(
                  label: 'Nominal Topup',
                  value: selectedMethod == TopupPaymentMethod.voucherMikrotik
                      ? 'Voucher'
                      : formatRupiah(_effectiveAmount),
                ),
                const SizedBox(height: 6),
                _SummaryLine(
                  label: 'Biaya Layanan',
                  value: formatRupiah(adminFee),
                ),
                const Divider(height: 18),
                _SummaryLine(
                  label: 'Total Bayar',
                  value: selectedMethod == TopupPaymentMethod.voucherMikrotik
                      ? 'Redeem Voucher'
                      : formatRupiah(totalPay),
                  isBold: true,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),

        SizedBox(
          height: 50,
          child: FilledButton.icon(
            onPressed: isSubmitting ? null : onSubmitTopup,
            icon: const Icon(Icons.bolt_rounded),
            label: Text(
              isSubmitting ? 'Memproses...' : 'Lanjutkan Topup',
            ),
          ),
        ),
      ],
    );

    if (onRefresh == null) return list;
    return RefreshIndicator(onRefresh: onRefresh!, child: list);
  }
}

class _SummaryLine extends StatelessWidget {
  const _SummaryLine({
    required this.label,
    required this.value,
    this.isBold = false,
  });

  final String label;
  final String value;
  final bool isBold;

  @override
  Widget build(BuildContext context) {
    final style = isBold
        ? Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)
        : Theme.of(context).textTheme.bodyMedium;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: style),
        Text(value, style: style),
      ],
    );
  }
}
