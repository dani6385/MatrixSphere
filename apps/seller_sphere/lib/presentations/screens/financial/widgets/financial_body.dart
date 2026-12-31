import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'financial_data.dart';

class FinancialBody extends StatefulWidget {
  final List<FinancialPeriodPoint> points;
  final String searchQuery;
  final Future<void> Function()? onRefresh;

  const FinancialBody({
    super.key,
    required this.points,
    this.searchQuery = '',
    this.onRefresh,
  });

  @override
  State<FinancialBody> createState() => _FinancialBodyState();
}

class _FinancialBodyState extends State<FinancialBody> {
  int? _selectedIndex;

  List<FinancialPeriodPoint> get _filteredPoints {
    final q = widget.searchQuery.trim().toLowerCase();
    if (q.isEmpty) return widget.points;
    return widget.points
        .where((p) => p.label.toLowerCase().contains(q))
        .toList();
  }

  String _formatCompactCurrency(double value) {
    final abs = value.abs();
    final sign = value < 0 ? '-' : '';
    if (abs >= 1e9) return '${sign}Rp ${(abs / 1e9).toStringAsFixed(2)}M';
    if (abs >= 1e6) return '${sign}Rp ${(abs / 1e6).toStringAsFixed(1)}jt';
    if (abs >= 1e3) return '${sign}Rp ${(abs / 1e3).toStringAsFixed(0)}rb';
    return '${sign}Rp ${abs.toStringAsFixed(0)}';
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final items = _filteredPoints;

    final totalRevenue =
        items.fold<double>(0, (sum, p) => sum + p.revenue);
    final totalSalary =
        items.fold<double>(0, (sum, p) => sum + p.salaryExpense);
    final totalOperational =
        items.fold<double>(0, (sum, p) => sum + p.operationalExpense);
    final totalInfra =
        items.fold<double>(0, (sum, p) => sum + p.infrastructureExpense);
    final totalTaxOther =
        items.fold<double>(0, (sum, p) => sum + p.taxAndOtherExpense);
    final totalExpense =
        totalSalary + totalOperational + totalInfra + totalTaxOther;
    final netProfit = totalRevenue - totalExpense;

    final activeIndex = (_selectedIndex != null &&
            _selectedIndex! >= 0 &&
            _selectedIndex! < items.length)
        ? _selectedIndex!
        : (items.isNotEmpty ? items.length - 1 : null);
    final activePoint = activeIndex != null ? items[activeIndex] : null;

    return RefreshIndicator(
      onRefresh: widget.onRefresh ?? () async {},
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          16,
          12,
          16,
          110 + MediaQuery.viewPaddingOf(context).bottom,
        ),
        children: [
          // KPI Cards
          Row(
            children: [
              Expanded(
                child: _KpiBox(
                  label: 'Pendapatan',
                  value: _formatCompactCurrency(totalRevenue),
                  color: const Color(0xFF16A34A),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _KpiBox(
                  label: 'Pengeluaran',
                  value: _formatCompactCurrency(totalExpense),
                  color: const Color(0xFFDC2626),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _KpiBox(
                  label: 'Laba Bersih',
                  value: _formatCompactCurrency(netProfit),
                  color: netProfit >= 0 ? scheme.primary : scheme.error,
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // Grafik Bertumpuk (Stacked Bar Chart)
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Grafik Bertumpuk: Pendapatan & Komponen Biaya',
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Ketuk salah satu kolom untuk melihat rincian periode.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                  ),
                  const SizedBox(height: 14),

                  // Legenda
                  const Wrap(
                    spacing: 12,
                    runSpacing: 6,
                    children: [
                      _LegendDot(color: Color(0xFF16A34A), label: 'Pendapatan'),
                      _LegendDot(color: Color(0xFF2563EB), label: 'Gaji'),
                      _LegendDot(color: Color(0xFFF59E0B), label: 'Operasional'),
                      _LegendDot(color: Color(0xFF8B5CF6), label: 'Infrastruktur'),
                      _LegendDot(color: Color(0xFFEF4444), label: 'Pajak & Lainnya'),
                    ],
                  ),

                  const SizedBox(height: 16),

                  if (items.isEmpty)
                    const SizedBox(
                      height: 200,
                      child: Center(child: Text('Tidak ada data periode.')),
                    )
                  else
                    GestureDetector(
                      onTapDown: (details) {
                        final box = context.findRenderObject() as RenderBox?;
                        if (box == null) return;
                        final width = items.length * 76.0;
                        final dx = details.localPosition.dx;
                        final idx = (dx / (width / items.length)).floor();
                        if (idx >= 0 && idx < items.length) {
                          setState(() => _selectedIndex = idx);
                        }
                      },
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: SizedBox(
                          width: math.max(
                            MediaQuery.sizeOf(context).width - 64,
                            items.length * 76.0,
                          ),
                          height: 230,
                          child: CustomPaint(
                            painter: _StackedFinancialChartPainter(
                              points: items,
                              selectedIndex: activeIndex,
                              gridColor: scheme.outlineVariant.withValues(
                                alpha: 0.45,
                              ),
                              labelColor: scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ),
                    ),

                  if (activePoint != null) ...[
                    const Divider(height: 24),
                    Text(
                      'Rincian Periode: ${activePoint.label}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    _BreakdownRow(
                      label: 'Pendapatan',
                      value: _formatCompactCurrency(activePoint.revenue),
                      color: const Color(0xFF16A34A),
                    ),
                    _BreakdownRow(
                      label: 'Gaji Karyawan',
                      value: _formatCompactCurrency(activePoint.salaryExpense),
                      color: const Color(0xFF2563EB),
                    ),
                    _BreakdownRow(
                      label: 'Operasional',
                      value: _formatCompactCurrency(
                        activePoint.operationalExpense,
                      ),
                      color: const Color(0xFFF59E0B),
                    ),
                    _BreakdownRow(
                      label: 'Infrastruktur / Telemetri',
                      value: _formatCompactCurrency(
                        activePoint.infrastructureExpense,
                      ),
                      color: const Color(0xFF8B5CF6),
                    ),
                    _BreakdownRow(
                      label: 'Pajak & Lainnya',
                      value: _formatCompactCurrency(
                        activePoint.taxAndOtherExpense,
                      ),
                      color: const Color(0xFFEF4444),
                    ),
                    const Divider(height: 14),
                    _BreakdownRow(
                      label: 'Laba Bersih',
                      value: _formatCompactCurrency(activePoint.netProfit),
                      color: activePoint.netProfit >= 0
                          ? scheme.primary
                          : scheme.error,
                      isBold: true,
                    ),
                  ],
                ],
              ),
            ),
          ),

          const SizedBox(height: 14),

          // Ringkasan Komposisi Biaya
          Text(
            'KOMPOSISI PENGELUARAN',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                ListTile(
                  dense: true,
                  leading: const Icon(Icons.payments_outlined, color: Color(0xFF2563EB)),
                  title: const Text('Gaji'),
                  trailing: Text(
                    _formatCompactCurrency(totalSalary),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  dense: true,
                  leading: const Icon(Icons.engineering_outlined, color: Color(0xFFF59E0B)),
                  title: const Text('Operasional'),
                  trailing: Text(
                    _formatCompactCurrency(totalOperational),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  dense: true,
                  leading: const Icon(Icons.router_outlined, color: Color(0xFF8B5CF6)),
                  title: const Text('Infrastruktur & Telemetri'),
                  trailing: Text(
                    _formatCompactCurrency(totalInfra),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  dense: true,
                  leading: const Icon(Icons.receipt_long_outlined, color: Color(0xFFEF4444)),
                  title: const Text('Pajak & Lainnya'),
                  trailing: Text(
                    _formatCompactCurrency(totalTaxOther),
                    style: const TextStyle(fontWeight: FontWeight.w700),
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

class _StackedFinancialChartPainter extends CustomPainter {
  final List<FinancialPeriodPoint> points;
  final int? selectedIndex;
  final Color gridColor;
  final Color labelColor;

  _StackedFinancialChartPainter({
    required this.points,
    required this.selectedIndex,
    required this.gridColor,
    required this.labelColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const topPad = 14.0;
    const bottomPad = 28.0;
    final chartHeight = math.max(1.0, size.height - topPad - bottomPad);

    double maxVal = 1;
    for (final p in points) {
      maxVal = math.max(maxVal, math.max(p.revenue, p.totalExpense));
    }

    // Garis grid horizontal
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    for (var i = 0; i <= 4; i++) {
      final y = topPad + (chartHeight * i / 4);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final slotWidth = size.width / points.length;
    const barGap = 6.0;

    for (var i = 0; i < points.length; i++) {
      final p = points[i];
      final left = i * slotWidth + 8;
      final groupWidth = math.max(20.0, slotWidth - 16);
      final singleBarWidth = (groupWidth - barGap) / 2;

      if (selectedIndex == i) {
        final highlightPaint = Paint()
          ..color = Colors.blueGrey.withValues(alpha: 0.12);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(
              i * slotWidth + 2,
              topPad - 4,
              slotWidth - 4,
              chartHeight + 10,
            ),
            const Radius.circular(8),
          ),
          highlightPaint,
        );
      }

      // Bar 1: Pendapatan
      final revH = (p.revenue / maxVal) * chartHeight;
      final revRect = RRect.fromRectAndCorners(
        Rect.fromLTWH(
          left,
          topPad + chartHeight - revH,
          singleBarWidth,
          revH,
        ),
        topLeft: const Radius.circular(4),
        topRight: const Radius.circular(4),
      );
      canvas.drawRRect(revRect, Paint()..color = const Color(0xFF16A34A));

      // Bar 2: Stacked Expense (Gaji -> Operasional -> Infrastruktur -> Pajak/Lain)
      final expLeft = left + singleBarWidth + barGap;
      final segments = [
        (p.salaryExpense, const Color(0xFF2563EB)),
        (p.operationalExpense, const Color(0xFFF59E0B)),
        (p.infrastructureExpense, const Color(0xFF8B5CF6)),
        (p.taxAndOtherExpense, const Color(0xFFEF4444)),
      ];

      var currentBottom = topPad + chartHeight;
      for (var s = 0; s < segments.length; s++) {
        final (val, color) = segments[s];
        final segH = (val / maxVal) * chartHeight;
        if (segH <= 0) continue;
        final segTop = currentBottom - segH;
        final isTop = s == segments.length - 1;
        final rect = isTop
            ? RRect.fromRectAndCorners(
                Rect.fromLTWH(expLeft, segTop, singleBarWidth, segH),
                topLeft: const Radius.circular(4),
                topRight: const Radius.circular(4),
              )
            : RRect.fromRectAndCorners(
                Rect.fromLTWH(expLeft, segTop, singleBarWidth, segH),
              );
        canvas.drawRRect(rect, Paint()..color = color);
        currentBottom = segTop;
      }

      // Label periode di bawah
      final tp = TextPainter(
        text: TextSpan(
          text: p.label,
          style: TextStyle(
            color: selectedIndex == i ? Colors.white : labelColor,
            fontSize: 11.5,
            fontWeight:
                selectedIndex == i ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(
        canvas,
        Offset(
          left + (groupWidth - tp.width) / 2,
          topPad + chartHeight + 8,
        ),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _StackedFinancialChartPainter oldDelegate) {
    return oldDelegate.points != points ||
        oldDelegate.selectedIndex != selectedIndex ||
        oldDelegate.gridColor != gridColor ||
        oldDelegate.labelColor != labelColor;
  }
}

class _KpiBox extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _KpiBox({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: scheme.onSurfaceVariant,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: color,
              fontSize: 14.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 5),
        Text(label, style: Theme.of(context).textTheme.labelSmall),
      ],
    );
  }
}

class _BreakdownRow extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final bool isBold;

  const _BreakdownRow({
    required this.label,
    required this.value,
    required this.color,
    this.isBold = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontWeight: isBold ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontWeight: isBold ? FontWeight.w800 : FontWeight.w600,
              color: isBold ? color : null,
            ),
          ),
        ],
      ),
    );
  }
}
