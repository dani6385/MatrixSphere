import 'package:flutter/material.dart';

import 'summary_main_drawer.dart';

enum SummaryChartStyle { bar, line }

class SummaryFilterResult {
  final RevenuePeriod period;
  final SummaryChartStyle chartStyle;

  const SummaryFilterResult({
    required this.period,
    required this.chartStyle,
  });
}

class SummaryEndDrawer extends StatefulWidget {
  final RevenuePeriod initialPeriod;
  final SummaryChartStyle initialChartStyle;
  final ValueChanged<SummaryFilterResult>? onApplyFilter;

  const SummaryEndDrawer({
    super.key,
    this.initialPeriod = RevenuePeriod.day,
    this.initialChartStyle = SummaryChartStyle.bar,
    this.onApplyFilter,
  });

  @override
  State<SummaryEndDrawer> createState() => _SummaryEndDrawerState();
}

class _SummaryEndDrawerState extends State<SummaryEndDrawer> {
  late RevenuePeriod _selectedPeriod;
  late SummaryChartStyle _selectedStyle;

  @override
  void initState() {
    super.initState();
    _selectedPeriod = widget.initialPeriod;
    _selectedStyle = widget.initialChartStyle;
  }

  String _periodLabel(RevenuePeriod period) {
    switch (period) {
      case RevenuePeriod.hour:
        return 'Jam';
      case RevenuePeriod.day:
        return 'Hari';
      case RevenuePeriod.month:
        return 'Bulan';
      case RevenuePeriod.year:
        return 'Tahun';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Pengaturan Grafik',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const Divider(),
              const SizedBox(height: 8),
              const Text(
                'Periode Waktu',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: RevenuePeriod.values.map((period) {
                  return ChoiceChip(
                    label: Text(_periodLabel(period)),
                    selected: _selectedPeriod == period,
                    onSelected: (_) {
                      setState(() => _selectedPeriod = period);
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),
              const Text(
                'Tipe Grafik',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              SegmentedButton<SummaryChartStyle>(
                segments: const [
                  ButtonSegment(
                    value: SummaryChartStyle.bar,
                    icon: Icon(Icons.bar_chart),
                    label: Text('Batang'),
                  ),
                  ButtonSegment(
                    value: SummaryChartStyle.line,
                    icon: Icon(Icons.show_chart),
                    label: Text('Garis'),
                  ),
                ],
                selected: {_selectedStyle},
                onSelectionChanged: (selection) {
                  setState(() => _selectedStyle = selection.first);
                },
              ),
              const Spacer(),
              ElevatedButton(
                onPressed: () {
                  widget.onApplyFilter?.call(
                    SummaryFilterResult(
                      period: _selectedPeriod,
                      chartStyle: _selectedStyle,
                    ),
                  );
                  Navigator.pop(context);
                },
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: const Text('Terapkan'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
