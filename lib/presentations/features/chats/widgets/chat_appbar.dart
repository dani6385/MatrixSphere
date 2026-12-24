import 'package:flutter/material.dart';

enum ChatFilterType { all, unread, favorites, groups }

class ChatAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final TextEditingController searchController;
  final ValueChanged<String> onSearchChanged;
  final ChatFilterType selectedFilter;
  final ValueChanged<ChatFilterType> onFilterChanged;
  final int unreadCount;
  final int groupCount;
  final VoidCallback? onNewChat;
  final VoidCallback? onMarkAllRead;

  const ChatAppBar({
    super.key,
    this.title = 'Messages',
    required this.searchController,
    required this.onSearchChanged,
    required this.selectedFilter,
    required this.onFilterChanged,
    this.unreadCount = 0,
    this.groupCount = 0,
    this.onNewChat,
    this.onMarkAllRead,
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
                          icon: const Icon(Icons.arrow_back, color: Colors.white),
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
                      icon: const Icon(Icons.more_vert, color: Color(0xFFE9EDEF)),
                      color: const Color(0xFF1F2C34),
                      onSelected: (value) {
                        if (value == 'new_chat') onNewChat?.call();
                        if (value == 'mark_read') onMarkAllRead?.call();
                      },
                      itemBuilder: (context) => const [
                        PopupMenuItem(
                          value: 'new_chat',
                          child: Text(
                            'Obrolan baru',
                            style: TextStyle(color: Colors.white),
                          ),
                        ),
                        PopupMenuItem(
                          value: 'mark_read',
                          child: Text(
                            'Tandai semua dibaca',
                            style: TextStyle(color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // Search bar bergaya pill gelap
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 2, 14, 10),
              child: TextField(
                controller: searchController,
                onChanged: onSearchChanged,
                style: const TextStyle(color: Color(0xFFE9EDEF), fontSize: 15),
                decoration: InputDecoration(
                  hintText: 'Cari pesan atau ruang obrolan',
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

            // Filter chips horizontal
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                children: [
                  _FilterChipItem(
                    label: 'Semua',
                    selected: selectedFilter == ChatFilterType.all,
                    onTap: () => onFilterChanged(ChatFilterType.all),
                  ),
                  const SizedBox(width: 8),
                  _FilterChipItem(
                    label: 'Belum dibaca',
                    count: unreadCount,
                    selected: selectedFilter == ChatFilterType.unread,
                    onTap: () => onFilterChanged(ChatFilterType.unread),
                  ),
                  const SizedBox(width: 8),
                  _FilterChipItem(
                    label: 'Favorit',
                    selected: selectedFilter == ChatFilterType.favorites,
                    onTap: () => onFilterChanged(ChatFilterType.favorites),
                  ),
                  const SizedBox(width: 8),
                  _FilterChipItem(
                    label: 'Grup',
                    count: groupCount,
                    selected: selectedFilter == ChatFilterType.groups,
                    onTap: () => onFilterChanged(ChatFilterType.groups),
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

class _FilterChipItem extends StatelessWidget {
  final String label;
  final int? count;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChipItem({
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
