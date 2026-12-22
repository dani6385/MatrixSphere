import 'package:flutter/material.dart';

enum ChatFilterType { all, unread, favorites, groups }

enum ChatMessageKind { text, photo, video }

enum ChatReadStatus { none, sent, delivered, read }

@immutable
class ChatThreadItem {
  final String id;
  final String name;
  final String? senderPrefix;
  final String lastMessage;
  final ChatMessageKind messageKind;
  final String timeLabel;
  final String avatarUrl;
  final int unreadCount;
  final bool isGroup;
  final bool isFavorite;
  final bool hasMentionBadge;
  final ChatReadStatus readStatus;

  const ChatThreadItem({
    required this.id,
    required this.name,
    this.senderPrefix,
    required this.lastMessage,
    this.messageKind = ChatMessageKind.text,
    required this.timeLabel,
    required this.avatarUrl,
    this.unreadCount = 0,
    this.isGroup = false,
    this.isFavorite = false,
    this.hasMentionBadge = false,
    this.readStatus = ChatReadStatus.none,
  });
}

class ChatBody extends StatefulWidget {
  final List<ChatThreadItem> threads;
  final String searchHint;
  final ValueChanged<ChatThreadItem>? onThreadTap;
  final VoidCallback? onAiSearchTap;

  const ChatBody({
    super.key,
    required this.threads,
    this.searchHint = 'Tanya AI atau cari',
    this.onThreadTap,
    this.onAiSearchTap,
  });

  @override
  State<ChatBody> createState() => _ChatBodyState();
}

class _ChatBodyState extends State<ChatBody> {
  final TextEditingController _searchController = TextEditingController();
  ChatFilterType _selectedFilter = ChatFilterType.all;
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  int get _unreadTotal =>
      widget.threads.where((t) => t.unreadCount > 0).length;

  int get _groupsTotal => widget.threads.where((t) => t.isGroup).length;

  List<ChatThreadItem> get _filteredThreads {
    final q = _query.trim().toLowerCase();
    return widget.threads.where((item) {
      final matchesFilter = switch (_selectedFilter) {
        ChatFilterType.all => true,
        ChatFilterType.unread => item.unreadCount > 0,
        ChatFilterType.favorites => item.isFavorite,
        ChatFilterType.groups => item.isGroup,
      };
      final matchesQuery = q.isEmpty ||
          item.name.toLowerCase().contains(q) ||
          item.lastMessage.toLowerCase().contains(q) ||
          (item.senderPrefix?.toLowerCase().contains(q) ?? false);
      return matchesFilter && matchesQuery;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    const bgColor = Color(0xFF0B100D);
    const searchFill = Color(0xFF232825);
    const accentGreen = Color(0xFF25D366);
    const selectedChipBg = Color(0xFF103522);
    const selectedChipBorder = Color(0xFF1D5C3B);
    const chipBg = Color(0xFF1A1F1C);

    final items = _filteredThreads;

    return ColoredBox(
      color: bgColor,
      child: ListView(
        padding: const EdgeInsets.only(bottom: 96),
        children: [
          // Search Bar Pill
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
            child: TextField(
              controller: _searchController,
              style: const TextStyle(color: Colors.white, fontSize: 15),
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: widget.searchHint,
                hintStyle: const TextStyle(color: Color(0xFF9EA7A0)),
                prefixIcon: const Icon(Icons.search, color: Color(0xFF9EA7A0)),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close, color: Color(0xFF9EA7A0)),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                      )
                    : (widget.onAiSearchTap == null
                        ? null
                        : IconButton(
                            icon: const Icon(
                              Icons.auto_awesome,
                              color: Color(0xFF9EA7A0),
                              size: 20,
                            ),
                            onPressed: widget.onAiSearchTap,
                          )),
                filled: true,
                fillColor: searchFill,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(28),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),

          // Filter Chips (Semua, Belum dibaca, Favorit, Grup)
          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                _FilterPill(
                  label: 'Semua',
                  selected: _selectedFilter == ChatFilterType.all,
                  selectedBg: selectedChipBg,
                  selectedBorder: selectedChipBorder,
                  unselectedBg: chipBg,
                  onTap: () =>
                      setState(() => _selectedFilter = ChatFilterType.all),
                ),
                const SizedBox(width: 8),
                _FilterPill(
                  label: 'Belum dibaca',
                  badge: _unreadTotal > 0 ? '$_unreadTotal' : null,
                  selected: _selectedFilter == ChatFilterType.unread,
                  selectedBg: selectedChipBg,
                  selectedBorder: selectedChipBorder,
                  unselectedBg: chipBg,
                  onTap: () =>
                      setState(() => _selectedFilter = ChatFilterType.unread),
                ),
                const SizedBox(width: 8),
                _FilterPill(
                  label: 'Favorit',
                  selected: _selectedFilter == ChatFilterType.favorites,
                  selectedBg: selectedChipBg,
                  selectedBorder: selectedChipBorder,
                  unselectedBg: chipBg,
                  onTap: () => setState(
                    () => _selectedFilter = ChatFilterType.favorites,
                  ),
                ),
                const SizedBox(width: 8),
                _FilterPill(
                  label: 'Grup',
                  badge: _groupsTotal > 0 ? '$_groupsTotal' : null,
                  selected: _selectedFilter == ChatFilterType.groups,
                  selectedBg: selectedChipBg,
                  selectedBorder: selectedChipBorder,
                  unselectedBg: chipBg,
                  onTap: () =>
                      setState(() => _selectedFilter = ChatFilterType.groups),
                ),
              ],
            ),
          ),

          const SizedBox(height: 10),

          // Daftar Chat
          if (items.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 48, horizontal: 24),
              child: Center(
                child: Text(
                  'Tidak ada percakapan yang cocok.',
                  style: TextStyle(color: Color(0xFF9EA7A0)),
                ),
              ),
            )
          else
            ...items.map(
              (item) => _ChatThreadTile(
                item: item,
                accentGreen: accentGreen,
                onTap: () => widget.onThreadTap?.call(item),
              ),
            ),
        ],
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  final String label;
  final String? badge;
  final bool selected;
  final Color selectedBg;
  final Color selectedBorder;
  final Color unselectedBg;
  final VoidCallback onTap;

  const _FilterPill({
    required this.label,
    this.badge,
    required this.selected,
    required this.selectedBg,
    required this.selectedBorder,
    required this.unselectedBg,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? selectedBg : unselectedBg,
      shape: StadiumBorder(
        side: BorderSide(
          color: selected ? selectedBorder : const Color(0xFF2B322E),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: selected
                      ? const Color(0xFF9BE7B8)
                      : const Color(0xFFB3BCB6),
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
              if (badge != null) ...[
                const SizedBox(width: 6),
                Text(
                  badge!,
                  style: TextStyle(
                    color: selected
                        ? const Color(0xFF9BE7B8)
                        : const Color(0xFF9EA7A0),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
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

class _ChatThreadTile extends StatelessWidget {
  final ChatThreadItem item;
  final Color accentGreen;
  final VoidCallback onTap;

  const _ChatThreadTile({
    required this.item,
    required this.accentGreen,
    required this.onTap,
  });

  Widget? _buildReadIcon() {
    switch (item.readStatus) {
      case ChatReadStatus.none:
        return null;
      case ChatReadStatus.sent:
        return const Icon(Icons.check, size: 16, color: Color(0xFF8E9992));
      case ChatReadStatus.delivered:
        return const Icon(Icons.done_all, size: 16, color: Color(0xFF8E9992));
      case ChatReadStatus.read:
        return const Icon(Icons.done_all, size: 16, color: Color(0xFF53BDEB));
    }
  }

  Widget? _buildKindIcon() {
    switch (item.messageKind) {
      case ChatMessageKind.text:
        return null;
      case ChatMessageKind.photo:
        return const Icon(Icons.photo, size: 15, color: Color(0xFF9EA7A0));
      case ChatMessageKind.video:
        return const Icon(Icons.videocam, size: 15, color: Color(0xFF9EA7A0));
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasUnread = item.unreadCount > 0;
    final readIcon = _buildReadIcon();
    final kindIcon = _buildKindIcon();

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            CircleAvatar(
              radius: 26,
              backgroundColor: const Color(0xFF232825),
              backgroundImage: NetworkImage(item.avatarUrl),
              onBackgroundImageError: (_, _) {},
              child: item.avatarUrl.isEmpty
                  ? Icon(
                      item.isGroup ? Icons.groups : Icons.person,
                      color: Colors.white70,
                    )
                  : null,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        item.timeLabel,
                        style: TextStyle(
                          color: hasUnread
                              ? accentGreen
                              : const Color(0xFF8E9992),
                          fontSize: 12,
                          fontWeight:
                              hasUnread ? FontWeight.w600 : FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      if (readIcon != null) ...[
                        readIcon,
                        const SizedBox(width: 4),
                      ],
                      if (item.senderPrefix != null) ...[
                        Text(
                          '~ ${item.senderPrefix}: ',
                          maxLines: 1,
                          style: const TextStyle(
                            color: Color(0xFF9EA7A0),
                            fontSize: 13.5,
                          ),
                        ),
                      ],
                      if (kindIcon != null) ...[
                        kindIcon,
                        const SizedBox(width: 4),
                      ],
                      Expanded(
                        child: Text(
                          item.lastMessage,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFF9EA7A0),
                            fontSize: 13.5,
                          ),
                        ),
                      ),
                      if (item.hasMentionBadge) ...[
                        const SizedBox(width: 6),
                        Text(
                          '@',
                          style: TextStyle(
                            color: accentGreen,
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                      if (hasUnread) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: accentGreen,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            item.unreadCount > 999
                                ? '999+'
                                : '${item.unreadCount}',
                            style: const TextStyle(
                              color: Color(0xFF062011),
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ],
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
