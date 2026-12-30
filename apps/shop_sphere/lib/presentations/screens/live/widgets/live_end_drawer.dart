import 'package:flutter/material.dart';

import '../data/live_data.dart';

class LiveEndDrawer extends StatelessWidget {
  const LiveEndDrawer({
    super.key,
    required this.activeFilter,
    required this.categories,
    required this.selectedCategory,
    required this.onFilterChanged,
    required this.onCategorySelected,
    required this.onReset,
    required this.liveCount,
    required this.scheduledCount,
  });

  final LiveFilter activeFilter;
  final List<String> categories;
  final String? selectedCategory;
  final ValueChanged<LiveFilter> onFilterChanged;
  final ValueChanged<String?> onCategorySelected;
  final VoidCallback onReset;
  final int liveCount;
  final int scheduledCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Drawer(
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 8, 8),
              child: Row(
                children: [
                  const Icon(Icons.tune_rounded),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Filter & Info Live',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tutup',
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _StatCard(
                          label: 'Sedang Live',
                          value: '$liveCount',
                          color: Colors.red.shade600,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _StatCard(
                          label: 'Terjadwal',
                          value: '$scheduledCount',
                          color: colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Status Siaran',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final option in LiveFilter.values)
                        ChoiceChip(
                          label: Text(option.label),
                          selected: activeFilter == option,
                          onSelected: (_) => onFilterChanged(option),
                        ),
                    ],
                  ),
                  if (categories.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    Text(
                      'Kategori',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ChoiceChip(
                          label: const Text('Semua'),
                          selected: selectedCategory == null,
                          onSelected: (_) => onCategorySelected(null),
                        ),
                        for (final cat in categories)
                          ChoiceChip(
                            label: Text(cat),
                            selected: selectedCategory == cat,
                            onSelected: (_) => onCategorySelected(cat),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(16),
              child: OutlinedButton.icon(
                onPressed: () {
                  onReset();
                  Navigator.of(context).pop();
                },
                icon: const Icon(Icons.restart_alt_rounded),
                label: const Text('Reset Filter'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: theme.textTheme.headlineSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 2),
          Text(label, style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}
