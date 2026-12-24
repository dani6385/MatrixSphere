import 'dart:math';

import 'package:flutter/material.dart';

import 'summary_enddrawer.dart';
import 'summary_main_drawer.dart';

class RevenuePoint {
  final String label;
  final double amount;

  const RevenuePoint({required this.label, required this.amount});
}

class SummaryBody extends StatefulWidget {
  final RevenuePeriod selectedPeriod;
  final SummaryChartStyle chartStyle;
  final Map<RevenuePeriod, List<RevenuePoint>> dataByPeriod;
  final ValueChanged<RevenuePeriod> onPeriodChanged;
  final String Function(double amount)? formatCurrency;

  const SummaryBody({
    super.key,
    required this.selectedPeriod,
    required this.chartStyle,
    required this.dataByPeriod,
    required this.onPeriodChanged,
    this.formatCurrency,
  });

  @override
  State<SummaryBody> createState() => _SummaryBodyState();
}

class _SummaryBodyState extends State<SummaryBody> {
  int? _selectedIndex;

  String _defaultFormatCurrency(double amount) {
    final intValue = amount.round();
    final str = intValue.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(str[i]);
    }
    return 'Rp ${buffer.toString()}';
  }

  String _format(double amount) {
    return widget.formatCurrency?.call(amount) ??
        _defaultFormatCurrency(amount);
  }

  String _periodTitle(RevenuePeriod period) {
    switch (period) {
      case RevenuePeriod.hour:
        return 'Per Jam';
      case RevenuePeriod.day:
        return 'Per Hari';
      case RevenuePeriod.month:
        return 'Per Bulan';
      case RevenuePeriod.year:
        return 'Per Tahun';
    }
  }

  @override
  void didUpdateWidget(covariant SummaryBody oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedPeriod != widget.selectedPeriod) {
      _selectedIndex = null;
    }
  }

  double _bottomNavPadding(BuildContext context) {
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    return bottomInset + 96.0;
  }

  void _handleChartTap(TapDownDetails details, Size size, int count) {
    if (count == 0 || size.width <= 0) return;
    final step = size.width / count;
    final index = (details.localPosition.dx / step).floor().clamp(0, count - 1);
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final points = widget.dataByPeriod[widget.selectedPeriod] ?? const [];
    final total = points.fold<double>(0, (sum, item) => sum + item.amount);
    final average = points.isEmpty ? 0.0 : total / points.length;
    final activePoint =
        (_selectedIndex != null &&
            _selectedIndex! >= 0 &&
            _selectedIndex! < points.length)
        ? points[_selectedIndex!]
        : null;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(12, 12, 12, _bottomNavPadding(context)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Selector Periode Cepat: Jam / Hari / Bulan / Tahun
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SegmentedButton<RevenuePeriod>(
              segments: const [
                ButtonSegment(
                  value: RevenuePeriod.hour,
                  label: Text('Jam'),
                  icon: Icon(Icons.schedule, size: 18),
                ),
                ButtonSegment(
                  value: RevenuePeriod.day,
                  label: Text('Hari'),
                  icon: Icon(Icons.today, size: 18),
                ),
                ButtonSegment(
                  value: RevenuePeriod.month,
                  label: Text('Bulan'),
                  icon: Icon(Icons.calendar_month, size: 18),
                ),
                ButtonSegment(
                  value: RevenuePeriod.year,
                  label: Text('Tahun'),
                  icon: Icon(Icons.date_range, size: 18),
                ),
              ],
              selected: {widget.selectedPeriod},
              onSelectionChanged: (selection) {
                widget.onPeriodChanged(selection.first);
              },
            ),
          ),
          const SizedBox(height: 16),

          // Kartu Ringkasan Total & Rata-rata
          Row(
            children: [
              Expanded(
                child: Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Total (${_periodTitle(widget.selectedPeriod)})',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.grey,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _format(total),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Rata-rata',
                          style: TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _format(average),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Kartu Grafik Pendapatan
          Card(
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Grafik Pendapatan ${_periodTitle(widget.selectedPeriod)}',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        widget.chartStyle == SummaryChartStyle.bar
                            ? 'Batang'
                            : 'Garis',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    activePoint != null
                        ? '${activePoint.label}: ${_format(activePoint.amount)}'
                        : 'Ketuk titik/batang grafik untuk melihat detail',
                    style: TextStyle(
                      fontSize: 12,
                      color: activePoint != null
                          ? Theme.of(context).colorScheme.primary
                          : Colors.grey,
                      fontWeight: activePoint != null
                          ? FontWeight.w600
                          : FontWeight.normal,
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 220,
                    width: double.infinity,
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final chartSize = Size(
                          constraints.maxWidth,
                          constraints.maxHeight,
                        );
                        return GestureDetector(
                          onTapDown: (details) => _handleChartTap(
                            details,
                            chartSize,
                            points.length,
                          ),
                          child: CustomPaint(
                            size: chartSize,
                            painter: _RevenueChartPainter(
                              points: points,
                              chartStyle: widget.chartStyle,
                              selectedIndex: _selectedIndex,
                              primaryColor: Theme.of(
                                context,
                              ).colorScheme.primary,
                              gridColor: Theme.of(context).dividerColor,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Daftar Rincian Data
          Text(
            'Rincian Data (${_periodTitle(widget.selectedPeriod)})',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          ...List.generate(points.length, (index) {
            final item = points[index];
            final isSelected = _selectedIndex == index;
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              color: isSelected
                  ? Theme.of(
                      context,
                    ).colorScheme.primaryContainer.withValues(alpha: 0.4)
                  : null,
              child: ListTile(
                onTap: () => setState(() => _selectedIndex = index),
                leading: CircleAvatar(child: Text('${index + 1}')),
                title: Text(item.label),
                trailing: Text(
                  _format(item.amount),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _RevenueChartPainter extends CustomPainter {
  final List<RevenuePoint> points;
  final SummaryChartStyle chartStyle;
  final int? selectedIndex;
  final Color primaryColor;
  final Color gridColor;

  _RevenueChartPainter({
    required this.points,
    required this.chartStyle,
    required this.selectedIndex,
    required this.primaryColor,
    required this.gridColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;

    const bottomLabelHeight = 24.0;
    const topPadding = 12.0;
    final plotHeight = max(1.0, size.height - bottomLabelHeight - topPadding);
    final maxValue = max(1.0, points.map((e) => e.amount).reduce(max));

    final gridPaint = Paint()
      ..color = gridColor.withValues(alpha: 0.35)
      ..strokeWidth = 1;

    // Garis grid horizontal (4 tingkat)
    for (int i = 0; i <= 3; i++) {
      final y = topPadding + (plotHeight * (i / 3));
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final slotWidth = size.width / points.length;

    if (chartStyle == SummaryChartStyle.bar) {
      final barWidth = max(6.0, slotWidth * 0.55);

      for (int i = 0; i < points.length; i++) {
        final ratio = (points[i].amount / maxValue).clamp(0.0, 1.0);
        final barHeight = ratio * plotHeight;
        final centerX = (i * slotWidth) + (slotWidth / 2);
        final left = centerX - (barWidth / 2);
        final top = topPadding + (plotHeight - barHeight);

        final rect = RRect.fromRectAndCorners(
          Rect.fromLTWH(left, top, barWidth, barHeight),
          topLeft: const Radius.circular(6),
          topRight: const Radius.circular(6),
        );

        final paint = Paint()
          ..color = (selectedIndex == i)
              ? primaryColor
              : primaryColor.withValues(alpha: 0.72);

        canvas.drawRRect(rect, paint);
        _drawXLabel(
          canvas,
          points[i].label,
          centerX,
          size.height - bottomLabelHeight + 4,
          slotWidth,
          selectedIndex == i,
        );
      }
    } else {
      final offsets = <Offset>[];
      for (int i = 0; i < points.length; i++) {
        final ratio = (points[i].amount / maxValue).clamp(0.0, 1.0);
        final centerX = (i * slotWidth) + (slotWidth / 2);
        final y = topPadding + (plotHeight - (ratio * plotHeight));
        offsets.add(Offset(centerX, y));
      }

      if (offsets.length > 1) {
        final linePath = Path()..moveTo(offsets.first.dx, offsets.first.dy);
        for (int i = 1; i < offsets.length; i++) {
          linePath.lineTo(offsets[i].dx, offsets[i].dy);
        }

        final linePaint = Paint()
          ..color = primaryColor
          ..strokeWidth = 2.5
          ..style = PaintingStyle.stroke;

        canvas.drawPath(linePath, linePaint);
      }

      for (int i = 0; i < offsets.length; i++) {
        final isSelected = selectedIndex == i;
        final dotPaint = Paint()
          ..color = isSelected ? primaryColor : Colors.white
          ..style = PaintingStyle.fill;
        final borderPaint = Paint()
          ..color = primaryColor
          ..strokeWidth = 2.5
          ..style = PaintingStyle.stroke;

        canvas.drawCircle(offsets[i], isSelected ? 6 : 4.5, dotPaint);
        canvas.drawCircle(offsets[i], isSelected ? 6 : 4.5, borderPaint);

        _drawXLabel(
          canvas,
          points[i].label,
          offsets[i].dx,
          size.height - bottomLabelHeight + 4,
          slotWidth,
          isSelected,
        );
      }
    }
  }

  void _drawXLabel(
    Canvas canvas,
    String text,
    double centerX,
    double y,
    double maxWidth,
    bool isSelected,
  ) {
    final textPainter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontSize: 10,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          color: isSelected ? primaryColor : Colors.grey.shade700,
        ),
      ),
      maxLines: 1,
      ellipsis: '…',
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: max(20.0, maxWidth - 4));

    textPainter.paint(canvas, Offset(centerX - (textPainter.width / 2), y));
  }

  @override
  bool shouldRepaint(covariant _RevenueChartPainter oldDelegate) {
    return oldDelegate.points != points ||
        oldDelegate.chartStyle != chartStyle ||
        oldDelegate.selectedIndex != selectedIndex ||
        oldDelegate.primaryColor != primaryColor;
  }
}
