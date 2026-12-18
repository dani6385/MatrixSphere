import 'package:flutter/material.dart';

class HomeEndFilterResult {
  final String category;
  final bool showMetricsSummary;

  const HomeEndFilterResult({
    required this.category,
    required this.showMetricsSummary,
  });
}

class HomeEndDrawer extends StatefulWidget {
  final String initialCategory;
  final bool initialShowMetrics;
  final ValueChanged<HomeEndFilterResult> onApplyFilter;

  const HomeEndDrawer({
    super.key,
    required this.initialCategory,
    required this.initialShowMetrics,
    required this.onApplyFilter,
  });

  @override
  State<HomeEndDrawer> createState() => _HomeEndDrawerState();
}

class _HomeEndDrawerState extends State<HomeEndDrawer> {
  static const List<String> _categories = [
    'Semua',
    'Operasional',
    'Ekosistem',
  ];

  late String _category;
  late bool _showMetrics;

  @override
  void initState() {
    super.initState();
    _category = widget.initialCategory;
    _showMetrics = widget.initialShowMetrics;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Drawer(
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.tune_rounded),
                  const SizedBox(width: 8),
                  Text(
                    'Filter & Tampilan Home',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Text(
                'Kategori Modul',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _categories.map((cat) {
                  return ChoiceChip(
                    label: Text(cat),
                    selected: _category == cat,
                    onSelected: (_) => setState(() => _category = cat),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text('Tampilkan Ringkasan Metrik'),
                subtitle: const Text('User aktif, approval & crash-free'),
                value: _showMetrics,
                onChanged: (val) => setState(() => _showMetrics = val),
              ),
              const Spacer(),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        setState(() {
                          _category = 'Semua';
                          _showMetrics = true;
                        });
                      },
                      child: const Text('Reset'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: () {
                        widget.onApplyFilter(
                          HomeEndFilterResult(
                            category: _category,
                            showMetricsSummary: _showMetrics,
                          ),
                        );
                        Navigator.of(context).pop();
                      },
                      child: const Text('Terapkan'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
