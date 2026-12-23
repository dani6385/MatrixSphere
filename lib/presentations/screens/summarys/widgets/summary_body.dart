
import 'package:flutter/material.dart';
import 'package:matrix_sphere/presentations/screens/summarys/data/summary_data.dart';

class SummaryBody extends StatefulWidget {
  final List<SellerPerformanceRecord> sellers;
  final List<CrossAppRecommendation> recommendations;
  final SummaryTier? initialTierFilter;
  final ValueChanged<SellerPerformanceRecord>? onOpenSellerDetail;

  const SummaryBody({
    super.key,
    required this.sellers,
    required this.recommendations,
    this.initialTierFilter,
    this.onOpenSellerDetail,
  });

  @override
  State<SummaryBody> createState() => _SummaryBodyState();
}

class _SummaryBodyState extends State<SummaryBody> {
  SummaryTier? _tierFilter;

  @override
  void initState() {
    super.initState();
    _tierFilter = widget.initialTierFilter;
  }

  @override
  void didUpdateWidget(covariant SummaryBody oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialTierFilter != widget.initialTierFilter) {
      _tierFilter = widget.initialTierFilter;
    }
  }

  String _tierLabel(SummaryTier tier) {
    switch (tier) {
      case SummaryTier.platinum:
        return 'Platinum';
      case SummaryTier.gold:
        return 'Gold';
      case SummaryTier.rising:
        return 'Rising';
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final filtered = _tierFilter == null
        ? widget.sellers
        : widget.sellers.where((s) => s.tier == _tierFilter).toList();

    final avgSatisfaction = widget.sellers.isEmpty
        ? 0.0
        : widget.sellers
                .map((s) => s.satisfactionPct)
                .reduce((a, b) => a + b) /
            widget.sellers.length;
    final totalPromos = widget.sellers
        .fold<int>(0, (sum, s) => sum + s.activePromosCount);
    final avgActiveDays = widget.sellers.isEmpty
        ? 0.0
        : widget.sellers
                .map((s) => s.sellerSphereActiveDays30d)
                .reduce((a, b) => a + b) /
            widget.sellers.length;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
        children: [
          Row(
            children: [
              Expanded(
                child: _KpiTile(
                  label: 'Kepuasan (CSAT)',
                  value: '${avgSatisfaction.toStringAsFixed(1)}%',
                  color: scheme.primary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _KpiTile(
                  label: 'Promo Aktif',
                  value: '$totalPromos kampanye',
                  color: Colors.teal,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _KpiTile(
                  label: 'Aktif Seller Sphere',
                  value: '${avgActiveDays.toStringAsFixed(0)}/30 hr',
                  color: Colors.amber.shade700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ChoiceChip(
                  label: const Text('Semua Tier'),
                  selected: _tierFilter == null,
                  onSelected: (_) => setState(() => _tierFilter = null),
                ),
                const SizedBox(width: 8),
                for (final tier in SummaryTier.values) ...[
                  ChoiceChip(
                    label: Text(_tierLabel(tier)),
                    selected: _tierFilter == tier,
                    onSelected: (_) => setState(() => _tierFilter = tier),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'SELLER BERPRESTASI & KONSISTEN',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                ),
          ),
          const SizedBox(height: 8),
          for (final seller in filtered)
            Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                contentPadding: const EdgeInsets.all(14),
                title: Row(
                  children: [
                    Expanded(
                      child: Text(
                        seller.storeName,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    Chip(label: Text('Skor ${seller.compositeScore}')),
                  ],
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 4),
                    Text(
                      '${seller.sellerName} • ${_tierLabel(seller.tier)} • ⭐ ${seller.rating.toStringAsFixed(1)} • CSAT ${seller.satisfactionPct.toStringAsFixed(1)}%',
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Seller Sphere: ${seller.sellerSphereActiveDays30d}/30 hr • Promo aktif: ${seller.activePromosCount} • Uptime: ${seller.networkUptimePct}% • Balas ~${seller.avgReplyMinutes.toStringAsFixed(1)} mnt',
                      style: TextStyle(
                        fontSize: 12,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(seller.highlightNote),
                  ],
                ),
                onTap: widget.onOpenSellerDetail == null
                    ? null
                    : () => widget.onOpenSellerDetail!(seller),
              ),
            ),
          const SizedBox(height: 10),
          Text(
            'REKOMENDASI ALAMI LINTAS APLIKASI',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                ),
          ),
          const SizedBox(height: 8),
          for (final rec in widget.recommendations)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: const Icon(Icons.auto_awesome_outlined),
                title: Text(
                  rec.title,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text('${rec.sourceApp} • ${rec.detail}'),
                trailing: Text(
                  rec.impactLabel,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: scheme.primary,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _KpiTile extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _KpiTile({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 15,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(label, style: const TextStyle(fontSize: 11)),
          ],
        ),
      ),
    );
  }
}
