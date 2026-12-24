import 'dart:math';

import 'package:flutter/material.dart';

class SystemCaseItem {
  final String id;
  final String title;
  final String subtitle;
  final String module; // Shop Sphere, Seller Sphere, Admin Mikrotik, Client Connect
  final String status; // Pending, Ditinjau, Selesai
  final String timestamp;
  final String? badgeText;

  const SystemCaseItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.module,
    required this.status,
    required this.timestamp,
    this.badgeText,
  });
}

class ModuleUserUsage {
  final String moduleName;
  final int activeUsers;
  final int totalSessions;
  final Color color;

  const ModuleUserUsage({
    required this.moduleName,
    required this.activeUsers,
    required this.totalSessions,
    required this.color,
  });
}

class SystemBody extends StatefulWidget {
  final TabController tabController;
  final List<SystemCaseItem> approvals;
  final List<SystemCaseItem> violations;
  final List<SystemCaseItem> complaints;
  final List<ModuleUserUsage> userUsages;
  final void Function(String id, bool approved)? onDecisionApproval;
  final ValueChanged<String>? onMarkResolved;

  const SystemBody({
    super.key,
    required this.tabController,
    required this.approvals,
    required this.violations,
    required this.complaints,
    required this.userUsages,
    this.onDecisionApproval,
    this.onMarkResolved,
  });

  @override
  State<SystemBody> createState() => _SystemBodyState();
}

class _SystemBodyState extends State<SystemBody> {
  int? _selectedModuleIndex;

  @override
  void didUpdateWidget(covariant SystemBody oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_selectedModuleIndex != null &&
        _selectedModuleIndex! >= widget.userUsages.length) {
      _selectedModuleIndex = null;
    }
  }

  double _bottomNavPadding(BuildContext context) {
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    return bottomInset + 96.0;
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'selesai':
      case 'disetujui':
        return Colors.green;
      case 'ditinjau':
        return Colors.blue;
      case 'ditolak':
        return Colors.red;
      default:
        return Colors.orange;
    }
  }

  void _handleChartTap(TapDownDetails details, Size size, int count) {
    if (count == 0 || size.width <= 0) return;
    final step = size.width / count;
    final index = (details.localPosition.dx / step).floor().clamp(0, count - 1);
    setState(() => _selectedModuleIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Material(
          color: Theme.of(context).colorScheme.surface,
          child: TabBar(
            controller: widget.tabController,
            isScrollable: true,
            tabs: const [
              Tab(icon: Icon(Icons.verified_user), text: 'Approval'),
              Tab(icon: Icon(Icons.gavel), text: 'Pelanggaran'),
              Tab(icon: Icon(Icons.support_agent), text: 'Komplain'),
              Tab(icon: Icon(Icons.groups), text: 'Grafik User'),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: widget.tabController,
            children: [
              _buildApprovalTab(context),
              _buildCaseListTab(
                context: context,
                items: widget.violations,
                emptyMessage: 'Tidak ada data pelanggaran toko.',
                showResolveAction: true,
              ),
              _buildCaseListTab(
                context: context,
                items: widget.complaints,
                emptyMessage: 'Tidak ada komplenan pelanggan.',
                showResolveAction: true,
              ),
              _buildUserUsageTab(context),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildApprovalTab(BuildContext context) {
    if (widget.approvals.isEmpty) {
      return const Center(child: Text('Tidak ada antrean approval.'));
    }

    return ListView.builder(
      padding: EdgeInsets.fromLTRB(12, 12, 12, _bottomNavPadding(context)),
      itemCount: widget.approvals.length,
      itemBuilder: (context, index) {
        final item = widget.approvals[index];
        final color = _statusColor(item.status);
        final isPending = item.status.toLowerCase() == 'pending';

        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Chip(
                      label: Text(item.module),
                      visualDensity: VisualDensity.compact,
                    ),
                    const Spacer(),
                    Text(
                      item.status,
                      style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  item.title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(item.subtitle),
                const SizedBox(height: 6),
                Text(
                  item.timestamp,
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
                if (isPending && widget.onDecisionApproval != null) ...[
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () =>
                            widget.onDecisionApproval!(item.id, false),
                        icon: const Icon(Icons.close, size: 18),
                        label: const Text('Tolak'),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton.icon(
                        onPressed: () =>
                            widget.onDecisionApproval!(item.id, true),
                        icon: const Icon(Icons.check, size: 18),
                        label: const Text('Setujui'),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildCaseListTab({
    required BuildContext context,
    required List<SystemCaseItem> items,
    required String emptyMessage,
    required bool showResolveAction,
  }) {
    if (items.isEmpty) {
      return Center(child: Text(emptyMessage));
    }

    return ListView.builder(
      padding: EdgeInsets.fromLTRB(12, 12, 12, _bottomNavPadding(context)),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        final color = _statusColor(item.status);
        final canResolve =
            showResolveAction && item.status.toLowerCase() != 'selesai';

        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Chip(
                      label: Text(item.module),
                      visualDensity: VisualDensity.compact,
                    ),
                    if (item.badgeText != null) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.red.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          item.badgeText!,
                          style: const TextStyle(
                            color: Colors.red,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                    const Spacer(),
                    Text(
                      item.status,
                      style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  item.title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(item.subtitle),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      item.timestamp,
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                    if (canResolve && widget.onMarkResolved != null)
                      TextButton.icon(
                        onPressed: () => widget.onMarkResolved!(item.id),
                        icon: const Icon(Icons.task_alt, size: 18),
                        label: const Text('Tandai Selesai'),
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildUserUsageTab(BuildContext context) {
    final usages = widget.userUsages;
    final totalUsers = usages.fold<int>(0, (sum, e) => sum + e.activeUsers);
    final selectedUsage =
        (_selectedModuleIndex != null &&
            _selectedModuleIndex! >= 0 &&
            _selectedModuleIndex! < usages.length)
        ? usages[_selectedModuleIndex!]
        : null;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(16, 16, 16, _bottomNavPadding(context)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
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
                        'Grafik Penggunaan User',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        'Total: $totalUsers User',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    selectedUsage != null
                        ? '${selectedUsage.moduleName}: ${selectedUsage.activeUsers} User Aktif (${selectedUsage.totalSessions} Sesi)'
                        : 'Ketuk batang aplikasi untuk melihat detail penggunaan',
                    style: TextStyle(
                      fontSize: 12,
                      color: selectedUsage != null
                          ? selectedUsage.color
                          : Colors.grey,
                      fontWeight: selectedUsage != null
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
                        final size = Size(
                          constraints.maxWidth,
                          constraints.maxHeight,
                        );
                        return GestureDetector(
                          onTapDown: (details) =>
                              _handleChartTap(details, size, usages.length),
                          child: CustomPaint(
                            size: size,
                            painter: _ModuleUsageChartPainter(
                              usages: usages,
                              selectedIndex: _selectedModuleIndex,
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
          Text(
            'Rincian per Aplikasi',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          ...List.generate(usages.length, (index) {
            final item = usages[index];
            final isSelected = _selectedModuleIndex == index;
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              color: isSelected ? item.color.withValues(alpha: 0.12) : null,
              child: ListTile(
                onTap: () => setState(() => _selectedModuleIndex = index),
                leading: CircleAvatar(
                  backgroundColor: item.color.withValues(alpha: 0.2),
                  child: Icon(Icons.apps, color: item.color),
                ),
                title: Text(
                  item.moduleName,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text('Total Sesi: ${item.totalSessions}'),
                trailing: Text(
                  '${item.activeUsers} User',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: item.color,
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _ModuleUsageChartPainter extends CustomPainter {
  final List<ModuleUserUsage> usages;
  final int? selectedIndex;
  final Color gridColor;

  _ModuleUsageChartPainter({
    required this.usages,
    required this.selectedIndex,
    required this.gridColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (usages.isEmpty) return;

    const bottomLabelHeight = 28.0;
    const topPadding = 14.0;
    final plotHeight = max(1.0, size.height - bottomLabelHeight - topPadding);
    final maxUsers = max(1, usages.map((e) => e.activeUsers).reduce(max));

    final gridPaint = Paint()
      ..color = gridColor.withValues(alpha: 0.35)
      ..strokeWidth = 1;

    for (int i = 0; i <= 3; i++) {
      final y = topPadding + (plotHeight * (i / 3));
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final slotWidth = size.width / usages.length;
    final barWidth = max(14.0, slotWidth * 0.48);

    for (int i = 0; i < usages.length; i++) {
      final item = usages[i];
      final ratio = (item.activeUsers / maxUsers).clamp(0.0, 1.0);
      final barHeight = ratio * plotHeight;
      final centerX = (i * slotWidth) + (slotWidth / 2);
      final left = centerX - (barWidth / 2);
      final top = topPadding + (plotHeight - barHeight);

      final rect = RRect.fromRectAndCorners(
        Rect.fromLTWH(left, top, barWidth, barHeight),
        topLeft: const Radius.circular(8),
        topRight: const Radius.circular(8),
      );

      final paint = Paint()
        ..color = selectedIndex == i
            ? item.color
            : item.color.withValues(alpha: 0.75);

      canvas.drawRRect(rect, paint);

      final shortLabel = item.moduleName.split(' ').first;
      final tp = TextPainter(
        text: TextSpan(
          text: shortLabel,
          style: TextStyle(
            fontSize: 11,
            fontWeight: selectedIndex == i
                ? FontWeight.bold
                : FontWeight.normal,
            color: selectedIndex == i ? item.color : Colors.grey.shade700,
          ),
        ),
        maxLines: 1,
        ellipsis: '…',
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: max(24.0, slotWidth - 6));

      tp.paint(
        canvas,
        Offset(centerX - (tp.width / 2), size.height - bottomLabelHeight + 6),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ModuleUsageChartPainter oldDelegate) {
    return oldDelegate.usages != usages ||
        oldDelegate.selectedIndex != selectedIndex ||
        oldDelegate.gridColor != gridColor;
  }
}
