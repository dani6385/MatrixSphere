import 'package:flutter/material.dart';
import 'package:matrix_sphere/presentations/helpers/telemetry/crash_free_calculator.dart';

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
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
          child: Column(
            children: [
              Icon(
                Icons.health_and_safety_rounded,
                color: accentColor,
                size: 19,
              ),
              const SizedBox(height: 4),
              Text(
                metrics.formatted,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 1),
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
  final int? pendingApprovalCount;
  final List<HomeModuleCardItem>? modules;
  final List<String>? recentActivities;
  final Future<void> Function() onRefresh;
  final VoidCallback? onCrashFreeTap;
  final VoidCallback? onApprovalTap;

  const HomeBody({
    super.key,
    this.showMetricsSummary = true,
    this.selectedCategory = HomeData.defaultCategory,
    this.quickStats,
    this.modules,
    this.recentActivities,
    required this.onRefresh,
    this.crashFreeMetrics,
    this.pendingApprovalCount,
    this.onCrashFreeTap,
    this.onApprovalTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final resolvedActivities =
        recentActivities ??
        HomeData.buildRecentActivities(
          pendingApprovalCount: pendingApprovalCount,
        );
    final resolvedModules =
        modules ??
        HomeData.filteredModules(
          context,
          selectedCategory,
          pendingApprovalCount: pendingApprovalCount,
        );
    final baseQuickStats =
        quickStats ??
        HomeData.buildQuickStats(pendingApprovalCount: pendingApprovalCount);
    final resolvedQuickStats = crashFreeMetrics != null
        ? baseQuickStats
              .where((stat) => stat.label.toLowerCase() != 'crash-free')
              .toList()
        : baseQuickStats;

    final bool isLandscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          14,
          12,
          14,
          (isLandscape ? 24 : 110) + MediaQuery.viewPaddingOf(context).bottom,
        ),
        children: [
          const SizedBox(height: 8),
          Text(
            'Aktivitas Terbaru',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Card(
            elevation: 0,
            color: colorScheme.surfaceContainerLow,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: resolvedActivities.map((activity) {
                return ListTile(
                  dense: true,
                  visualDensity: VisualDensity.compact,
                  leading: Icon(
                    Icons.fiber_manual_record_rounded,
                    size: 9,
                    color: colorScheme.primary,
                  ),
                  title: Text(
                    activity,
                    style: theme.textTheme.bodySmall,
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 12),
          if (showMetricsSummary) ...[
            Row(
              children: [
                ...resolvedQuickStats.map((stat) {
                  final bool isApproval =
                      stat.label.toLowerCase() == 'approval';
                  final bool isCrashFree =
                      stat.label.toLowerCase() == 'crash-free';
                  final VoidCallback? cardOnTap = isApproval
                      ? onApprovalTap
                      : (isCrashFree ? onCrashFreeTap : null);
                  final String displayValue =
                      (isApproval && pendingApprovalCount != null)
                      ? pendingApprovalCount.toString()
                      : stat.value;
                  return Expanded(
                    child: Card(
                      elevation: 0,
                      clipBehavior: Clip.antiAlias,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      color: colorScheme.surfaceContainerLow,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(
                          color: colorScheme.outlineVariant.withValues(
                            alpha: 0.5,
                          ),
                        ),
                      ),
                      child: InkWell(
                        onTap: cardOnTap,
                        borderRadius: BorderRadius.circular(12),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: 10,
                            horizontal: 8,
                          ),
                          child: Column(
                            children: [
                              Icon(
                                stat.icon,
                                color: colorScheme.primary,
                                size: 19,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                displayValue,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 1),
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
            const SizedBox(height: 14),
          ],

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Modul Matrix Sphere',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              Chip(
                label: Text(selectedCategory),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
          const SizedBox(height: 8),
          LayoutBuilder(
            builder: (context, constraints) {
              final double maxWidth = constraints.maxWidth;
              final int crossAxisCount;
              final double childAspectRatio;

              if (maxWidth >= 1200) {
                crossAxisCount = 6;
                childAspectRatio = 1.15;
              } else if (maxWidth >= 900) {
                crossAxisCount = 5;
                childAspectRatio = 1.12;
              } else if (maxWidth >= 600) {
                crossAxisCount = 4;
                childAspectRatio = 1.08;
              } else {
                // Mode potret: 3 kartu ringkas per baris
                crossAxisCount = 3;
                childAspectRatio = 0.92;
              }

              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: resolvedModules.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: crossAxisCount,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: childAspectRatio,
                ),
                itemBuilder: (context, index) {
                  final item = resolvedModules[index];
                  return Card(
                    elevation: 0,
                    margin: EdgeInsets.zero,
                    clipBehavior: Clip.antiAlias,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(
                        color: colorScheme.outlineVariant.withValues(
                          alpha: 0.6,
                        ),
                      ),
                    ),
                    child: InkWell(
                      onTap: item.onTap,
                      child: Padding(
                        padding: const EdgeInsets.all(10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: item.color.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Icon(
                                    item.icon,
                                    color: item.color,
                                    size: 18,
                                  ),
                                ),
                                if (item.badgeCount != null)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 1,
                                    ),
                                    decoration: BoxDecoration(
                                      color: colorScheme.secondaryContainer,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      item.badgeCount!,
                                      style: theme.textTheme.labelSmall
                                          ?.copyWith(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                  ),
                              ],
                            ),
                            const Spacer(),
                            Text(
                              item.title,
                              style: theme.textTheme.labelLarge?.copyWith(
                                fontWeight: FontWeight.w700,
                                fontSize: 12.5,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              item.subtitle,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                                fontSize: 10,
                                height: 1.2,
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
              );
            },
          ),
        ],
      ),
    );
  }
}
