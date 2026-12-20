import 'package:flutter/material.dart';

enum NotificationFilterType { all, unread, system, telemetry }

class NotificationAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final TextEditingController searchController;
  final ValueChanged<String> onSearchChanged;
  final NotificationFilterType selectedFilter;
  final ValueChanged<NotificationFilterType> onFilterChanged;
  final int unreadCount;
  final VoidCallback? onMarkAllRead;
  final VoidCallback? onClearAll;

  const NotificationAppBar({
    super.key,
    this.title = 'Notifications',
    required this.searchController,
    required this.onSearchChanged,
    required this.selectedFilter,
    required this.onFilterChanged,
    this.unreadCount = 0,
    this.onMarkAllRead,
    this.onClearAll,
  });

  static const double _barHeight = 152;

  @override
  Size get preferredSize => const Size.fromHeight(_barHeight);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Material(
      color: const Color(0xFF0B141A),
      child: SafeArea(
        bottom: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: 54,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    if (Navigator.canPop(context))
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: IconButton(
                          icon: const Icon(
                            Icons.arrow_back,
                            color: Colors.white,
                          ),
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                      ),
                    Expanded(
                      child: Text(
                        title,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ),
                    PopupMenuButton<String>(
                      icon: const Icon(
                        Icons.more_vert,
                        color: Color(0xFFE9EDEF),
                      ),
                      color: const Color(0xFF1F2C34),
                      onSelected: (value) {
                        if (value == 'mark_all_read') onMarkAllRead?.call();
                        if (value == 'clear_all') onClearAll?.call();
                      },
                      itemBuilder: (context) => const [
                        PopupMenuItem(
                          value: 'mark_all_read',
                          child: Text(
                            'Tandai semua dibaca',
                            style: TextStyle(color: Colors.white),
                          ),
                        ),
                        PopupMenuItem(
                          value: 'clear_all',
                          child: Text(
                            'Bersihkan notifikasi',
                            style: TextStyle(color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 2, 14, 10),
              child: TextField(
                controller: searchController,
                onChanged: onSearchChanged,
                style: const TextStyle(color: Color(0xFFE9EDEF), fontSize: 15),
                decoration: InputDecoration(
                  hintText: 'Cari notifikasi, modul, atau log',
                  hintStyle: const TextStyle(
                    color: Color(0xFF8696A0),
                    fontSize: 14,
                  ),
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    color: Color(0xFF8696A0),
                    size: 21,
                  ),
                  suffixIcon: searchController.text.isEmpty
                      ? null
                      : IconButton(
                          icon: const Icon(
                            Icons.close_rounded,
                            color: Color(0xFF8696A0),
                            size: 19,
                          ),
                          onPressed: () {
                            searchController.clear();
                            onSearchChanged('');
                          },
                        ),
                  filled: true,
                  fillColor: const Color(0xFF202C33),
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(vertical: 10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(28),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                children: [
                  _NotificationFilterChip(
                    label: 'Semua',
                    selected: selectedFilter == NotificationFilterType.all,
                    onTap: () => onFilterChanged(NotificationFilterType.all),
                  ),
                  const SizedBox(width: 8),
                  _NotificationFilterChip(
                    label: 'Belum dibaca',
                    count: unreadCount,
                    selected: selectedFilter == NotificationFilterType.unread,
                    onTap: () => onFilterChanged(NotificationFilterType.unread),
                  ),
                  const SizedBox(width: 8),
                  _NotificationFilterChip(
                    label: 'Sistem',
                    selected: selectedFilter == NotificationFilterType.system,
                    onTap: () => onFilterChanged(NotificationFilterType.system),
                  ),
                  const SizedBox(width: 8),
                  _NotificationFilterChip(
                    label: 'Telemetri',
                    selected: selectedFilter == NotificationFilterType.telemetry,
                    onTap: () =>
                        onFilterChanged(NotificationFilterType.telemetry),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NotificationFilterChip extends StatelessWidget {
  final String label;
  final int? count;
  final bool selected;
  final VoidCallback onTap;

  const _NotificationFilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.count,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor =
        selected ? const Color(0xFF103629) : const Color(0xFF202C33);
    final fgColor =
        selected ? const Color(0xFF25D366) : const Color(0xFF8696A0);

    return Material(
      color: bgColor,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: fgColor,
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
              if (count != null && count! > 0) ...[
                const SizedBox(width: 6),
                Text(
                  '$count',
                  style: TextStyle(
                    color: fgColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
