import 'package:flutter/material.dart';
import 'package:seller_sphere/presentations/screens/home/data/home_data.dart';

class HomeBody extends StatelessWidget {
  final bool showMetricsSummary;
  final String selectedCategory;
  final SellerHomeMetrics? metrics;
  final int unreadChats;
  final int unreadNotifications;
  final Future<void> Function() onRefresh;
  final VoidCallback? onPendingOrdersTap;
  final VoidCallback? onLowStockTap;
  final VoidCallback? onRevenueTap;

  const HomeBody({
    super.key,
    this.showMetricsSummary = true,
    this.selectedCategory = HomeData.defaultCategory,
    this.metrics,
    this.unreadChats = 0,
    this.unreadNotifications = 0,
    required this.onRefresh,
    this.onPendingOrdersTap,
    this.onLowStockTap,
    this.onRevenueTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final resolvedActivities = HomeData.buildRecentActivities(metrics: metrics);
    final resolvedQuickStats = HomeData.buildQuickStats(
      metrics: metrics,
      onPendingOrdersTap: onPendingOrdersTap,
      onLowStockTap: onLowStockTap,
      onRevenueTap: onRevenueTap,
    );
    final resolvedModules = HomeData.filteredModules(
      context,
      selectedCategory,
      metrics: metrics,
      unreadChats: unreadChats,
      unreadNotifications: unreadNotifications,
    );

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
              children: resolvedQuickStats.map((stat) {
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
                      onTap: stat.onTap,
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
                              stat.value,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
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
              }).toList(),
            ),
            const SizedBox(height: 14),
          ],
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Modul Seller Sphere',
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
