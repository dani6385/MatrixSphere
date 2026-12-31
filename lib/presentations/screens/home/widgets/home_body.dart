import 'package:flutter/material.dart';
import 'package:matrix_sphere/presentations/helpers/crash_free_calculator.dart';

import 'package:matrix_sphere/presentations/screens/home/data/home_data.dart';

class HomeQuickStatItem {
  final String label;
  final String value;
  final IconData icon;

  const HomeQuickStatItem({
    required this.label,
    required this.value,
    required this.icon,
  });
}

class HomeModuleCardItem {
  final String id;
  final String title;
  final String subtitle;
  final String category;
  final IconData icon;
  final Color color;
  final String? badgeCount;
  final VoidCallback onTap;

  const HomeModuleCardItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.category,
    required this.icon,
    required this.color,
    this.badgeCount,
    required this.onTap,
  });
}

class _CrashFreeStatCard extends StatelessWidget {
  final CrashFreeMetrics metrics;
  final VoidCallback? onTap;

  const _CrashFreeStatCard({required this.metrics, this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final Color accentColor;
    if (metrics.percentage >= 99.0) {
      accentColor = Colors.green.shade600;
    } else if (metrics.percentage >= 95.0) {
      accentColor = Colors.amber.shade700;
    } else {
      accentColor = colorScheme.error;
    }

    return Card(
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      margin: const EdgeInsets.symmetric(horizontal: 4),
      color: colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
          child: Column(
            children: [
              Icon(
                Icons.health_and_safety_rounded,
                color: accentColor,
                size: 22,
              ),
              const SizedBox(height: 6),
              Text(
                metrics.formatted,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Crash-Free',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class HomeBody extends StatelessWidget {
  final bool showMetricsSummary;
  final String selectedCategory;
  final List<HomeQuickStatItem>? quickStats;
  final CrashFreeMetrics? crashFreeMetrics;
  final List<HomeModuleCardItem>? modules;
  final List<String>? recentActivities;
  final Future<void> Function() onRefresh;
  final VoidCallback? onCrashFreeTap;

  const HomeBody({
    super.key,
    this.showMetricsSummary = true,
    this.selectedCategory = HomeData.defaultCategory,
    this.quickStats,
    this.modules,
    this.recentActivities,
    required this.onRefresh,
    this.crashFreeMetrics,
    this.onCrashFreeTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final resolvedActivities = recentActivities ?? HomeData.recentActivities;
    final resolvedModules =
        modules ?? HomeData.filteredModules(context, selectedCategory);
    final baseQuickStats = quickStats ?? HomeData.quickStats;
    final resolvedQuickStats = crashFreeMetrics != null
        ? baseQuickStats
            .where((stat) => stat.label.toLowerCase() != 'crash-free')
            .toList()
        : baseQuickStats;

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          16,
          16,
          16,
          110 + MediaQuery.viewPaddingOf(context).bottom,
        ),
        children: [
          const SizedBox(height: 22),
          Text(
            'Aktivitas Terbaru',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Card(
            elevation: 0,
            color: colorScheme.surfaceContainerLow,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              children: resolvedActivities.map((activity) {
                return ListTile(
                  dense: true,
                  leading: Icon(
                    Icons.fiber_manual_record_rounded,
                    size: 10,
                    color: colorScheme.primary,
                  ),
                  title: Text(activity),
                );
              }).toList(),
            ),
          ),
          if (showMetricsSummary) ...[
            Row(
              children: [
                ...resolvedQuickStats.map((stat) {
                  return Expanded(
                    child: Card(
                      elevation: 0,
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      color: colorScheme.surfaceContainerLow,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(
                          color: colorScheme.outlineVariant.withValues(
                            alpha: 0.5,
                          ),
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: 14,
                          horizontal: 10,
                        ),
                        child: Column(
                          children: [
                            Icon(
                              stat.icon,
                              color: colorScheme.primary,
                              size: 22,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              stat.value,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              stat.label,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
                if (crashFreeMetrics != null)
                  Expanded(
                    child: _CrashFreeStatCard(
                      metrics: crashFreeMetrics!,
                      onTap: onCrashFreeTap,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 20),
          ],

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Modul Matrix Sphere',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              Chip(
                label: Text(selectedCategory),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
          const SizedBox(height: 10),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: resolvedModules.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.18,
            ),
            itemBuilder: (context, index) {
              final item = resolvedModules[index];
              return Card(
                elevation: 0,
                clipBehavior: Clip.antiAlias,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(
                    color: colorScheme.outlineVariant.withValues(alpha: 0.6),
                  ),
                ),
                child: InkWell(
                  onTap: item.onTap,
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: item.color.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                item.icon,
                                color: item.color,
                                size: 20,
                              ),
                            ),
                            if (item.badgeCount != null)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: colorScheme.secondaryContainer,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  item.badgeCount!,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const Spacer(),
                        Text(
                          item.title,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          item.subtitle,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
