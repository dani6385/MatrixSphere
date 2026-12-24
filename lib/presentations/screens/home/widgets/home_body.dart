import 'package:flutter/material.dart';
import 'package:matrix_sphere/presentations/helpers/crash_free_calculator.dart';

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
  final List<double>? usageByDay;
  final List<String>? dayLabels;
  final VoidCallback onTap;

  const HomeModuleCardItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.category,
    required this.icon,
    required this.color,
    this.badgeCount,
    this.usageByDay,
    this.dayLabels,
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

class _UsageLineChart extends StatelessWidget {
  final List<double> values;
  final List<String> labels;
  final Color color;

  const _UsageLineChart({
    required this.values,
    required this.labels,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final safeValues = values.isEmpty ? const <double>[0] : values;
    final maxVal = safeValues.reduce((a, b) => a > b ? a : b);
    final maxText = maxVal >= 1000
        ? '${(maxVal / 1000).toStringAsFixed(1)}k'
        : maxVal.toStringAsFixed(0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Penggunaan / hari',
              style: theme.textTheme.labelSmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
                fontSize: 10,
              ),
            ),
            Text(
              'Max $maxText',
              style: theme.textTheme.labelSmall?.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
                fontSize: 10,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        SizedBox(
          height: 44,
          child: CustomPaint(
            painter: _UsageLinePainter(
              values: safeValues,
              lineColor: color,
              gridColor: colorScheme.outlineVariant.withValues(alpha: 0.45),
            ),
          ),
        ),
        const SizedBox(height: 3),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              labels.isNotEmpty ? labels.first : 'Sen',
              style: theme.textTheme.labelSmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
                fontSize: 9.5,
              ),
            ),
            if (labels.length > 2)
              Text(
                labels[labels.length ~/ 2],
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  fontSize: 9.5,
                ),
              ),
            Text(
              labels.isNotEmpty ? labels.last : 'Min',
              style: theme.textTheme.labelSmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
                fontSize: 9.5,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _UsageLinePainter extends CustomPainter {
  final List<double> values;
  final Color lineColor;
  final Color gridColor;

  const _UsageLinePainter({
    required this.values,
    required this.lineColor,
    required this.gridColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;

    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 0.8;

    for (final ratio in const [0.0, 0.5, 1.0]) {
      final y = size.height * ratio;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final minVal = values.reduce((a, b) => a < b ? a : b);
    final maxVal = values.reduce((a, b) => a > b ? a : b);
    final span = (maxVal - minVal) == 0 ? 1.0 : (maxVal - minVal);

    final points = <Offset>[];
    final count = values.length;
    for (var i = 0; i < count; i++) {
      final x = count == 1 ? size.width / 2 : (i / (count - 1)) * size.width;
      final normalized = (values[i] - minVal) / span;
      final y = size.height - 4 - (normalized * (size.height - 8));
      points.add(Offset(x, y));
    }

    final linePath = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      linePath.lineTo(points[i].dx, points[i].dy);
    }

    final fillPath = Path.from(linePath)
      ..lineTo(points.last.dx, size.height)
      ..lineTo(points.first.dx, size.height)
      ..close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          lineColor.withValues(alpha: 0.24),
          lineColor.withValues(alpha: 0.01),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    canvas.drawPath(fillPath, fillPaint);

    final linePaint = Paint()
      ..color = lineColor
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(linePath, linePaint);

    final dotPaint = Paint()..color = lineColor;
    for (final pt in points) {
      canvas.drawCircle(pt, 2.2, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _UsageLinePainter oldDelegate) {
    return oldDelegate.values != values ||
        oldDelegate.lineColor != lineColor ||
        oldDelegate.gridColor != gridColor;
  }
}

class HomeBody extends StatelessWidget {
  final bool showMetricsSummary;
  final String selectedCategory;
  final List<HomeQuickStatItem> quickStats;
  final CrashFreeMetrics? crashFreeMetrics;
  final List<HomeModuleCardItem> modules;
  final List<String> recentActivities;
  final Future<void> Function() onRefresh;
  final dynamic onCrashFreeTap;

  const HomeBody({
    super.key,
    required this.showMetricsSummary,
    required this.selectedCategory,
    required this.quickStats,
    required this.modules,
    required this.recentActivities,
    required this.onRefresh,
    this.crashFreeMetrics,
    this.onCrashFreeTap,
  });

  List<double> _fallbackUsageFor(String id) {
    final seed = id.codeUnits.fold<int>(0, (acc, c) => (acc * 31 + c) % 97);
    return List<double>.generate(7, (i) {
      final wave = ((seed + i * 19) % 45) + 15;
      return wave.toDouble();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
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
              children: recentActivities.map((activity) {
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
                ...quickStats.map((stat) {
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
            itemCount: modules.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 0.96,
            ),
            itemBuilder: (context, index) {
              final item = modules[index];
              final usageValues = item.usageByDay ?? _fallbackUsageFor(item.id);
              final dayLabels = item.dayLabels ??
                  const ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];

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
                        const SizedBox(height: 10),
                        _UsageLineChart(
                          values: usageValues,
                          labels: dayLabels,
                          color: item.color,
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
