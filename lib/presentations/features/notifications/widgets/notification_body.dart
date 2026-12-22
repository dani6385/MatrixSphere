import 'package:flutter/material.dart';
import 'notification_data.dart';

class NotificationBody extends StatefulWidget {
  final List<NotificationItem> items;
  final Set<String> selectedIds;
  final bool isSelectionMode;
  final String? errorBanner;
  final Future<void> Function()? onRefresh;
  final ValueChanged<NotificationItem>? onItemTap;
  final ValueChanged<NotificationItem>? onToggleRead;
  final ValueChanged<NotificationItem>? onTogglePin;
  final ValueChanged<NotificationItem>? onDismissDelete;
  final ValueChanged<String>? onToggleSelect;

  const NotificationBody({
    super.key,
    required this.items,
    required this.selectedIds,
    required this.isSelectionMode,
    this.errorBanner,
    this.onRefresh,
    this.onItemTap,
    this.onToggleRead,
    this.onTogglePin,
    this.onDismissDelete,
    this.onToggleSelect,
  });

  @override
  State<NotificationBody> createState() => _NotificationBodyState();
}

class _NotificationBodyState extends State<NotificationBody> {
  final TextEditingController _searchController = TextEditingController();
  NotificationCategory? _selectedCategory;
  bool _onlyUnread = false;
  bool _onlyCritical = false;
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<NotificationItem> get _filteredItems {
    final q = _query.trim().toLowerCase();
    final filtered = widget.items.where((item) {
      if (_onlyUnread && item.isRead) return false;
      if (_onlyCritical && item.severity != NotificationSeverity.critical) {
        return false;
      }
      if (_selectedCategory != null && item.category != _selectedCategory) {
        return false;
      }
      if (q.isEmpty) return true;
      return item.title.toLowerCase().contains(q) ||
          item.body.toLowerCase().contains(q) ||
          (item.actorName?.toLowerCase().contains(q) ?? false) ||
          (item.sourcePath?.toLowerCase().contains(q) ?? false);
    }).toList();

    filtered.sort((a, b) {
      if (a.isPinned != b.isPinned) return a.isPinned ? -1 : 1;
      return b.timestamp.compareTo(a.timestamp);
    });
    return filtered;
  }

  String _bucketLabel(DateTime ts, DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final itemDay = DateTime(ts.year, ts.month, ts.day);
    final diffDays = today.difference(itemDay).inDays;
    if (diffDays <= 0) return 'Hari ini';
    if (diffDays == 1) return 'Kemarin';
    return 'Lebih lama';
  }

  String _formatRelativeTime(DateTime ts, DateTime now) {
    final diff = now.difference(ts);
    if (diff.inMinutes < 1) return 'Baru saja';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m lalu';
    if (diff.inHours < 24) return '${diff.inHours}j lalu';
    return '${ts.day.toString().padLeft(2, '0')}/${ts.month.toString().padLeft(2, '0')}';
  }

  (IconData icon, Color color, String label) _categoryMeta(
    NotificationCategory category,
    ColorScheme scheme,
  ) {
    switch (category) {
      case NotificationCategory.system:
        return (Icons.dns_outlined, scheme.primary, 'Sistem');
      case NotificationCategory.approval:
        return (Icons.verified_user_outlined, Colors.teal, 'Approval');
      case NotificationCategory.telemetry:
        return (Icons.sensors, Colors.indigo, 'Telemetri');
      case NotificationCategory.attendance:
        return (Icons.badge_outlined, Colors.amber.shade800, 'Absensi');
      case NotificationCategory.security:
        return (Icons.shield_outlined, scheme.error, 'Keamanan');
    }
  }

  Color _severityColor(NotificationSeverity severity, ColorScheme scheme) {
    switch (severity) {
      case NotificationSeverity.info:
        return scheme.primary;
      case NotificationSeverity.warning:
        return Colors.orange;
      case NotificationSeverity.critical:
        return scheme.error;
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final now = DateTime.now();
    final filtered = _filteredItems;

    // Bangun daftar flat dengan section header
    final List<Object> rows = [];
    String? lastBucket;
    for (final item in filtered) {
      final bucket = item.isPinned ? 'Disematkan' : _bucketLabel(item.timestamp, now);
      if (bucket != lastBucket) {
        rows.add(bucket);
        lastBucket = bucket;
      }
      rows.add(item);
    }

    return Column(
      children: [
        if (widget.errorBanner != null && widget.errorBanner!.isNotEmpty)
          MaterialBanner(
            backgroundColor: scheme.errorContainer,
            content: Text(
              widget.errorBanner!,
              style: TextStyle(color: scheme.onErrorContainer),
            ),
            leading: Icon(Icons.error_outline, color: scheme.error),
            actions: [
              TextButton(
                onPressed: widget.onRefresh == null ? null : () => widget.onRefresh!(),
                child: const Text('Coba lagi'),
              ),
            ],
          ),

        // Search bar
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
          child: TextField(
            controller: _searchController,
            onChanged: (v) => setState(() => _query = v),
            decoration: InputDecoration(
              hintText: 'Cari notifikasi, aktor, atau path RTDB...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _query = '');
                      },
                    ),
              isDense: true,
              filled: true,
              fillColor: scheme.surfaceContainerHighest.withValues(alpha: 0.55),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),

        // Filter row
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: Row(
            children: [
              FilterChip(
                label: const Text('Belum dibaca'),
                selected: _onlyUnread,
                onSelected: (v) => setState(() => _onlyUnread = v),
              ),
              const SizedBox(width: 8),
              FilterChip(
                avatar: Icon(Icons.warning_amber_rounded, size: 16, color: scheme.error),
                label: const Text('Kritis'),
                selected: _onlyCritical,
                onSelected: (v) => setState(() => _onlyCritical = v),
              ),
              const SizedBox(width: 8),
              for (final cat in NotificationCategory.values) ...[
                ChoiceChip(
                  label: Text(_categoryMeta(cat, scheme).$3),
                  selected: _selectedCategory == cat,
                  onSelected: (_) => setState(
                    () => _selectedCategory = _selectedCategory == cat ? null : cat,
                  ),
                ),
                const SizedBox(width: 8),
              ],
            ],
          ),
        ),

        // List
        Expanded(
          child: RefreshIndicator(
            onRefresh: widget.onRefresh ?? () async {},
            child: rows.isEmpty
                ? ListView(
                    children: [
                      const SizedBox(height: 96),
                      Icon(
                        Icons.notifications_off_outlined,
                        size: 56,
                        color: scheme.onSurfaceVariant,
                      ),
                      const SizedBox(height: 12),
                      Center(
                        child: Text(
                          'Tidak ada notifikasi yang sesuai.',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Center(
                        child: Text(
                          'Tarik ke bawah untuk menyinkronkan ulang.',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                        ),
                      ),
                    ],
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    itemCount: rows.length,
                    itemBuilder: (context, index) {
                      final entry = rows[index];
                      if (entry is String) {
                        return Padding(
                          padding: const EdgeInsets.fromLTRB(4, 14, 4, 6),
                          child: Text(
                            entry.toUpperCase(),
                            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.8,
                                ),
                          ),
                        );
                      }

                      final item = entry as NotificationItem;
                      final isSelected = widget.selectedIds.contains(item.id);
                      final (catIcon, catColor, catLabel) =
                          _categoryMeta(item.category, scheme);
                      final sevColor = _severityColor(item.severity, scheme);

                      final card = Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        color: isSelected
                            ? scheme.secondaryContainer.withValues(alpha: 0.65)
                            : (item.isRead
                                ? scheme.surface
                                : scheme.primaryContainer.withValues(alpha: 0.22)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: BorderSide(
                            color: item.severity == NotificationSeverity.critical
                                ? scheme.error.withValues(alpha: 0.55)
                                : scheme.outlineVariant.withValues(alpha: 0.5),
                          ),
                        ),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () {
                            if (widget.isSelectionMode) {
                              widget.onToggleSelect?.call(item.id);
                            } else {
                              widget.onItemTap?.call(item);
                            }
                          },
                          onLongPress: () => widget.onToggleSelect?.call(item.id),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (widget.isSelectionMode) ...[
                                  Checkbox(
                                    value: isSelected,
                                    onChanged: (_) =>
                                        widget.onToggleSelect?.call(item.id),
                                  ),
                                  const SizedBox(width: 4),
                                ] else ...[
                                  Container(
                                    width: 42,
                                    height: 42,
                                    decoration: BoxDecoration(
                                      color: catColor.withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Icon(catIcon, color: catColor),
                                  ),
                                  const SizedBox(width: 12),
                                ],
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          if (!item.isRead)
                                            Container(
                                              width: 8,
                                              height: 8,
                                              margin: const EdgeInsets.only(right: 6),
                                              decoration: BoxDecoration(
                                                color: sevColor,
                                                shape: BoxShape.circle,
                                              ),
                                            ),
                                          Expanded(
                                            child: Text(
                                              item.title,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontWeight: item.isRead
                                                    ? FontWeight.w500
                                                    : FontWeight.w700,
                                                fontSize: 15,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            _formatRelativeTime(item.timestamp, now),
                                            style: Theme.of(context)
                                                .textTheme
                                                .labelSmall
                                                ?.copyWith(
                                                  color: scheme.onSurfaceVariant,
                                                ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        item.body,
                                        maxLines: 3,
                                        overflow: TextOverflow.ellipsis,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodyMedium
                                            ?.copyWith(
                                              color: scheme.onSurfaceVariant,
                                            ),
                                      ),
                                      const SizedBox(height: 8),
                                      Wrap(
                                        spacing: 6,
                                        runSpacing: 4,
                                        crossAxisAlignment: WrapCrossAlignment.center,
                                        children: [
                                          _MiniTag(label: catLabel, color: catColor),
                                          if (item.severity != NotificationSeverity.info)
                                            _MiniTag(
                                              label: item.severity.name.toUpperCase(),
                                              color: sevColor,
                                            ),
                                          if (item.isPinned)
                                            const Icon(Icons.push_pin, size: 14),
                                          if (item.sourcePath != null)
                                            Text(
                                              item.sourcePath!,
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .labelSmall
                                                  ?.copyWith(
                                                    color: scheme.onSurfaceVariant,
                                                  ),
                                            ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                if (!widget.isSelectionMode && widget.onTogglePin != null)
                                  IconButton(
                                    visualDensity: VisualDensity.compact,
                                    icon: Icon(
                                      item.isPinned
                                          ? Icons.push_pin
                                          : Icons.push_pin_outlined,
                                      size: 18,
                                    ),
                                    tooltip: item.isPinned ? 'Lepas semat' : 'Sematkan',
                                    onPressed: () => widget.onTogglePin!(item),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      );

                      if (widget.isSelectionMode || widget.onDismissDelete == null) {
                        return card;
                      }

                      return Dismissible(
                        key: ValueKey(item.id),
                        background: Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          alignment: Alignment.centerLeft,
                          decoration: BoxDecoration(
                            color: scheme.primaryContainer,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.mark_email_read, color: scheme.onPrimaryContainer),
                              const SizedBox(width: 8),
                              Text(
                                item.isRead ? 'Tandai belum dibaca' : 'Tandai dibaca',
                                style: TextStyle(
                                  color: scheme.onPrimaryContainer,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        secondaryBackground: Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          alignment: Alignment.centerRight,
                          decoration: BoxDecoration(
                            color: scheme.errorContainer,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Text(
                                'Hapus',
                                style: TextStyle(
                                  color: scheme.onErrorContainer,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Icon(Icons.delete_outline, color: scheme.onErrorContainer),
                            ],
                          ),
                        ),
                        confirmDismiss: (direction) async {
                          if (direction == DismissDirection.startToEnd) {
                            widget.onToggleRead?.call(item);
                            return false;
                          }
                          return true;
                        },
                        onDismissed: (_) => widget.onDismissDelete!(item),
                        child: card,
                      );
                    },
                  ),
          ),
        ),
      ],
    );
  }
}

class _MiniTag extends StatelessWidget {
  final String label;
  final Color color;

  const _MiniTag({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
