import 'package:flutter/material.dart';
import 'package:matrix_sphere/presentations/screens/systems/data/system_data.dart';

class SystemBody extends StatefulWidget {
  final List<SellerWatchRecord> records;
  final String searchQuery;
  final void Function(SellerWatchRecord record, SellerActionStatus nextStatus)
      onUpdateStatus;
  final Future<void> Function()? onRefresh;

  const SystemBody({
    super.key,
    required this.records,
    this.searchQuery = '',
    required this.onUpdateStatus,
    this.onRefresh,
  });

  @override
  State<SystemBody> createState() => _SystemBodyState();
}

class _SystemBodyState extends State<SystemBody> {
  SellerRiskLevel? _riskFilter;

  String _violationLabel(SellerViolationType type) {
    switch (type) {
      case SellerViolationType.policyViolation:
        return 'Pelanggaran Kebijakan';
      case SellerViolationType.unhandledComplaint:
        return 'Komplain Belum Ditangani';
      case SellerViolationType.ratingDrop:
        return 'Rating Turun Drastis';
      case SellerViolationType.lateFulfillment:
        return 'Keterlambatan Kirim';
    }
  }

  String _statusLabel(SellerActionStatus status) {
    switch (status) {
      case SellerActionStatus.open:
        return 'Terbuka';
      case SellerActionStatus.warned:
        return 'SP / Peringatan';
      case SellerActionStatus.escalated:
        return 'Dieskalasi';
      case SellerActionStatus.suspended:
        return 'Dibekukan';
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final q = widget.searchQuery.trim().toLowerCase();

    final filtered = widget.records.where((r) {
      if (_riskFilter != null && r.riskLevel != _riskFilter) return false;
      if (q.isEmpty) return true;
      return r.storeName.toLowerCase().contains(q) ||
          r.sellerName.toLowerCase().contains(q) ||
          r.sellerId.toLowerCase().contains(q) ||
          r.notes.toLowerCase().contains(q);
    }).toList();

    final totalComplaints = widget.records.fold<int>(
      0,
      (sum, r) => sum + r.unhandledComplaints,
    );
    final ratingDrops = widget.records
        .where((r) => r.ratingDelta <= -0.4)
        .length;
    final violations = widget.records.fold<int>(
      0,
      (sum, r) => sum + r.violationCount30d,
    );

    return RefreshIndicator(
      onRefresh: widget.onRefresh ?? () async {},
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
        children: [
          Row(
            children: [
              Expanded(
                child: _KpiCard(
                  label: 'Pelanggaran (30h)',
                  value: '$violations',
                  color: scheme.error,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _KpiCard(
                  label: 'Komplain Open',
                  value: '$totalComplaints',
                  color: Colors.orange,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _KpiCard(
                  label: 'Rating Turun',
                  value: '$ratingDrops toko',
                  color: scheme.primary,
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
                  label: const Text('Semua Risiko'),
                  selected: _riskFilter == null,
                  onSelected: (_) => setState(() => _riskFilter = null),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Kritis'),
                  selected: _riskFilter == SellerRiskLevel.critical,
                  onSelected: (_) => setState(
                    () => _riskFilter = SellerRiskLevel.critical,
                  ),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Peringatan'),
                  selected: _riskFilter == SellerRiskLevel.warning,
                  onSelected: (_) => setState(
                    () => _riskFilter = SellerRiskLevel.warning,
                  ),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Normal'),
                  selected: _riskFilter == SellerRiskLevel.normal,
                  onSelected: (_) =>
                      setState(() => _riskFilter = SellerRiskLevel.normal),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          for (final item in filtered)
            Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${item.storeName} (${item.sellerId})',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15.5,
                                ),
                              ),
                              Text(
                                'Seller: ${item.sellerName} • ${_violationLabel(item.primaryViolation)}',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Chip(
                          label: Text('Skor ${item.riskScore}'),
                          backgroundColor: item.riskLevel == SellerRiskLevel.critical
                              ? scheme.errorContainer
                              : (item.riskLevel == SellerRiskLevel.warning
                                  ? Colors.amber.withValues(alpha: 0.25)
                                  : scheme.surfaceContainerHighest),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        _MetricTag(
                          text:
                              'Rating ${item.previousRating.toStringAsFixed(1)} → ${item.currentRating.toStringAsFixed(1)} (${item.ratingDelta >= 0 ? '+' : ''}${item.ratingDelta.toStringAsFixed(1)})',
                        ),
                        _MetricTag(
                          text:
                              'Komplain: ${item.unhandledComplaints} (terlama ${item.oldestComplaintHours}j)',
                        ),
                        _MetricTag(text: 'Status: ${_statusLabel(item.actionStatus)}'),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(item.notes, style: const TextStyle(fontSize: 13)),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () => widget.onUpdateStatus(
                            item,
                            SellerActionStatus.warned,
                          ),
                          child: const Text('Beri SP'),
                        ),
                        const SizedBox(width: 6),
                        OutlinedButton(
                          onPressed: () => widget.onUpdateStatus(
                            item,
                            SellerActionStatus.escalated,
                          ),
                          child: const Text('Eskalasi'),
                        ),
                        const SizedBox(width: 6),
                        FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: scheme.error,
                            foregroundColor: scheme.onError,
                          ),
                          onPressed: () => widget.onUpdateStatus(
                            item,
                            SellerActionStatus.suspended,
                          ),
                          child: const Text('Bekukan'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _KpiCard extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _KpiCard({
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
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(label, style: const TextStyle(fontSize: 11.5)),
          ],
        ),
      ),
    );
  }
}

class _MetricTag extends StatelessWidget {
  final String text;

  const _MetricTag({required this.text});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(text, style: const TextStyle(fontSize: 11.5)),
    );
  }
}
