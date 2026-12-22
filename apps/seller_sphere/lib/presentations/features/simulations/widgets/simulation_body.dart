import 'package:flutter/material.dart';
import 'simulation_data.dart';

class SimulationBody extends StatelessWidget {
  final CakeSimulationInput input;
  final ValueChanged<CakeSimulationInput> onChanged;
  final VoidCallback? onApplyToTransactionNote;

  const SimulationBody({
    super.key,
    required this.input,
    required this.onChanged,
    this.onApplyToTransactionNote,
  });

  String _formatRp(double value) {
    final neg = value < 0 ? '-' : '';
    final abs = value.abs();
    if (abs >= 1e6) return '${neg}Rp ${(abs / 1e6).toStringAsFixed(2)} jt';
    if (abs >= 1e3) return '${neg}Rp ${(abs / 1e3).toStringAsFixed(0)} rb';
    return '${neg}Rp ${abs.toStringAsFixed(0)}';
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final res = CakeSimulationResult.fromInput(input);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        // Ringkasan Utama: Berapa Pack?
        Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'HASIL SIMULASI (${input.flourKg.toStringAsFixed(1)} KG TEPUNG)',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                      ),
                ),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      '${res.fullPacks}',
                      style: TextStyle(
                        fontSize: 38,
                        fontWeight: FontWeight.w800,
                        color: scheme.primary,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'pack (${res.totalPieces} pcs)',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ],
                ),
                if (res.remainderPieces > 0)
                  Text(
                    'Sisa adonan: ${res.remainderPieces} pcs (belum genap 1 pack)',
                    style: TextStyle(
                      color: scheme.onSurfaceVariant,
                      fontSize: 12.5,
                    ),
                  ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _MetricChip(
                        label: 'Adonan Bersih',
                        value: '${(res.usableDoughGrams / 1000).toStringAsFixed(2)} kg',
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _MetricChip(
                        label: 'HPP / Pack',
                        value: _formatRp(res.hppPerPack),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: _MetricChip(
                        label: 'Est. Omzet',
                        value: _formatRp(res.estimatedRevenue),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _MetricChip(
                        label: 'Est. Laba Kotor',
                        value: _formatRp(res.estimatedGrossProfit),
                        accent: res.estimatedGrossProfit >= 0
                            ? const Color(0xFF16A34A)
                            : scheme.error,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 14),

        // Parameter Adonan & Pack
        Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Parameter Adonan & Kemasan',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 10),
                _SliderField(
                  label: 'Berat Tepung',
                  valueText: '${input.flourKg.toStringAsFixed(1)} kg',
                  value: input.flourKg.clamp(0.5, 25.0),
                  min: 0.5,
                  max: 25.0,
                  divisions: 49,
                  onChanged: (v) => onChanged(input.copyWith(flourKg: v)),
                ),
                _SliderField(
                  label: 'Rasio Total Adonan (x Tepung)',
                  valueText: '${input.hydrationFactor.toStringAsFixed(1)}x',
                  value: input.hydrationFactor.clamp(1.2, 4.0),
                  min: 1.2,
                  max: 4.0,
                  divisions: 28,
                  onChanged: (v) =>
                      onChanged(input.copyWith(hydrationFactor: v)),
                ),
                _SliderField(
                  label: 'Berat per Kue',
                  valueText: '${input.weightPerPieceGrams.toStringAsFixed(0)} g',
                  value: input.weightPerPieceGrams.clamp(10, 250),
                  min: 10,
                  max: 250,
                  divisions: 48,
                  onChanged: (v) =>
                      onChanged(input.copyWith(weightPerPieceGrams: v)),
                ),
                _SliderField(
                  label: 'Isi per Pack',
                  valueText: '${input.piecesPerPack} pcs',
                  value: input.piecesPerPack.toDouble().clamp(1, 24),
                  min: 1,
                  max: 24,
                  divisions: 23,
                  onChanged: (v) =>
                      onChanged(input.copyWith(piecesPerPack: v.round())),
                ),
                _SliderField(
                  label: 'Susut / Reject Adonan',
                  valueText: '${input.wastePercent.toStringAsFixed(0)}%',
                  value: input.wastePercent.clamp(0, 25),
                  min: 0,
                  max: 25,
                  divisions: 25,
                  onChanged: (v) => onChanged(input.copyWith(wastePercent: v)),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 14),

        // Parameter Biaya & Harga Jual
        Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Biaya & Harga Jual',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 10),
                _SliderField(
                  label: 'Bahan Tambahan / 1 kg Tepung',
                  valueText: _formatRp(input.extraIngredientsCostPerKgFlour),
                  value: input.extraIngredientsCostPerKgFlour
                      .clamp(10000, 200000),
                  min: 10000,
                  max: 200000,
                  divisions: 38,
                  onChanged: (v) => onChanged(
                    input.copyWith(extraIngredientsCostPerKgFlour: v),
                  ),
                ),
                _SliderField(
                  label: 'Kemasan / Pack',
                  valueText: _formatRp(input.packagingCostPerPack),
                  value: input.packagingCostPerPack.clamp(500, 15000),
                  min: 500,
                  max: 15000,
                  divisions: 29,
                  onChanged: (v) =>
                      onChanged(input.copyWith(packagingCostPerPack: v)),
                ),
                _SliderField(
                  label: 'Harga Jual / Pack',
                  valueText: _formatRp(input.sellingPricePerPack),
                  value: input.sellingPricePerPack.clamp(5000, 150000),
                  min: 5000,
                  max: 150000,
                  divisions: 29,
                  onChanged: (v) =>
                      onChanged(input.copyWith(sellingPricePerPack: v)),
                ),
                const Divider(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Total Modal Bahan & Kemasan'),
                    Text(
                      _formatRp(res.totalCost),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),

        if (onApplyToTransactionNote != null) ...[
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: onApplyToTransactionNote,
            icon: const Icon(Icons.calculate_outlined),
            label: const Text('Salin Ringkasan Batch Produksi'),
          ),
        ],
      ],
    );
  }
}

class _SliderField extends StatelessWidget {
  final String label;
  final String valueText;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final ValueChanged<double> onChanged;

  const _SliderField({
    required this.label,
    required this.valueText,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(child: Text(label)),
            Text(
              valueText,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ],
        ),
        Slider(
          value: value,
          min: min,
          max: max,
          divisions: divisions,
          onChanged: onChanged,
        ),
      ],
    );
  }
}

class _MetricChip extends StatelessWidget {
  final String label;
  final String value;
  final Color? accent;

  const _MetricChip({
    required this.label,
    required this.value,
    this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = accent ?? scheme.onSurface;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
