import 'package:flutter/material.dart';

import 'notification_appbar.dart';

enum NotificationCategory { system, telemetry, approval, chat }

class HardcodedNotificationItem {
  final String id;
  final String title;
  final String subtitle;
  final String module;
  final String timeLabel;
  final NotificationCategory category;
  final bool isUnread;

  const HardcodedNotificationItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.module,
    required this.timeLabel,
    required this.category,
    this.isUnread = false,
  });

  HardcodedNotificationItem copyWith({bool? isUnread}) {
    return HardcodedNotificationItem(
      id: id,
      title: title,
      subtitle: subtitle,
      module: module,
      timeLabel: timeLabel,
      category: category,
      isUnread: isUnread ?? this.isUnread,
    );
  }
}

class NotificationBody extends StatefulWidget {
  final NotificationFilterType filter;
  final String searchQuery;
  final ValueChanged<int>? onUnreadCountChanged;
  final ValueChanged<HardcodedNotificationItem>? onItemTap;
  final int markAllReadTick;
  final int clearAllTick;

  const NotificationBody({
    super.key,
    this.filter = NotificationFilterType.all,
    this.searchQuery = '',
    this.onUnreadCountChanged,
    this.onItemTap,
    this.markAllReadTick = 0,
    this.clearAllTick = 0,
  });

  @override
  State<NotificationBody> createState() => _NotificationBodyState();
}

class _NotificationBodyState extends State<NotificationBody> {
  List<HardcodedNotificationItem> _items = [
    const HardcodedNotificationItem(
      id: 'notif-1',
      title: 'Approval Toko Baru: Berkah Jaya Mart',
      subtitle: 'Menunggu verifikasi dokumen seller pada modul System.',
      module: 'System',
      timeLabel: '00:18',
      category: NotificationCategory.approval,
      isUnread: true,
    ),
    const HardcodedNotificationItem(
      id: 'notif-2',
      title: 'Crash Fatal Terdeteksi di Matrix Sphere',
      subtitle: '3 laporan gesture/zone error tercatat di Monitor (Edge Win32).',
      module: 'Monitor',
      timeLabel: '23:45',
      category: NotificationCategory.telemetry,
      isUnread: true,
    ),
    const HardcodedNotificationItem(
      id: 'notif-3',
      title: 'Sinkronisasi RTDB /user_chats Aktif',
      subtitle: 'Aturan permission_denied sudah diperbarui untuk ruang chat.',
      module: 'Messages',
      timeLabel: '21:10',
      category: NotificationCategory.chat,
      isUnread: true,
    ),
    const HardcodedNotificationItem(
      id: 'notif-4',
      title: 'Laporan Pendapatan Harian Siap',
      subtitle: 'Ringkasan transaksi jam, hari, bulan & tahun telah diperbarui.',
      module: 'Summary',
      timeLabel: '18:30',
      category: NotificationCategory.system,
      isUnread: false,
    ),
    const HardcodedNotificationItem(
      id: 'notif-5',
      title: 'Akses Router Node-04 Diminta',
      subtitle: 'Admin Mikrotik mengajukan izin konfigurasi hotspot wilayah timur.',
      module: 'System',
      timeLabel: 'Kemarin',
      category: NotificationCategory.approval,
      isUnread: false,
    ),
  ];

  @override
  void didUpdateWidget(covariant NotificationBody oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.markAllReadTick != oldWidget.markAllReadTick) {
      setState(() {
        _items = _items.map((e) => e.copyWith(isUnread: false)).toList();
      });
      _emitUnreadCount();
    }

    if (widget.clearAllTick != oldWidget.clearAllTick) {
      setState(() => _items = []);
      _emitUnreadCount();
    }
  }

  void _emitUnreadCount() {
    final unread = _items.where((e) => e.isUnread).length;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      widget.onUnreadCountChanged?.call(unread);
    });
  }

  IconData _iconFor(NotificationCategory category) {
    switch (category) {
      case NotificationCategory.telemetry:
        return Icons.health_and_safety_rounded;
      case NotificationCategory.approval:
        return Icons.verified_user_rounded;
      case NotificationCategory.chat:
        return Icons.chat_bubble_rounded;
      case NotificationCategory.system:
        return Icons.notifications_active_rounded;
    }
  }

  Color _colorFor(NotificationCategory category) {
    switch (category) {
      case NotificationCategory.telemetry:
        return const Color(0xFFFF6B6B);
      case NotificationCategory.approval:
        return const Color(0xFFFFB020);
      case NotificationCategory.chat:
        return const Color(0xFF25D366);
      case NotificationCategory.system:
        return const Color(0xFF53BDEB);
    }
  }

  Future<void> _handleRefresh() async {
    await Future<void>.delayed(const Duration(milliseconds: 350));
    if (!mounted) return;
    _emitUnreadCount();
  }

  @override
  Widget build(BuildContext context) {
    final query = widget.searchQuery.trim().toLowerCase();
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;

    final filtered = _items.where((item) {
      final matchesFilter = switch (widget.filter) {
        NotificationFilterType.all => true,
        NotificationFilterType.unread => item.isUnread,
        NotificationFilterType.system =>
          item.category == NotificationCategory.system ||
              item.category == NotificationCategory.approval,
        NotificationFilterType.telemetry =>
          item.category == NotificationCategory.telemetry,
      };
      if (!matchesFilter) return false;

      if (query.isEmpty) return true;
      return item.title.toLowerCase().contains(query) ||
          item.subtitle.toLowerCase().contains(query) ||
          item.module.toLowerCase().contains(query);
    }).toList();

    return Container(
      color: const Color(0xFF0B141A),
      child: RefreshIndicator(
        color: const Color(0xFF25D366),
        backgroundColor: const Color(0xFF202C33),
        onRefresh: _handleRefresh,
        child: filtered.isEmpty
            ? ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: const [
                  SizedBox(height: 160),
                  Center(
                    child: Text(
                      'Tidak ada notifikasi yang cocok.',
                      style: TextStyle(color: Color(0xFF8696A0)),
                    ),
                  ),
                ],
              )
            : ListView.separated(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(0, 6, 0, bottomInset + 96),
                itemCount: filtered.length,
                separatorBuilder: (_, _) => const Divider(
                  height: 1,
                  indent: 74,
                  endIndent: 16,
                  color: Color(0xFF1C272E),
                ),
                itemBuilder: (context, index) {
                  final item = filtered[index];
                  final accent = _colorFor(item.category);

                  return InkWell(
                    onTap: () {
                      setState(() {
                        _items = _items
                            .map(
                              (e) => e.id == item.id
                                  ? e.copyWith(isUnread: false)
                                  : e,
                            )
                            .toList();
                      });
                      _emitUnreadCount();
                      widget.onItemTap?.call(item);
                    },
                    child: Container(
                      color: item.isUnread
                          ? const Color(0xFF111D24)
                          : Colors.transparent,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          CircleAvatar(
                            radius: 24,
                            backgroundColor: accent.withValues(alpha: 0.16),
                            child: Icon(
                              _iconFor(item.category),
                              color: accent,
                              size: 22,
                            ),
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
                                        item.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: const Color(0xFFE9EDEF),
                                          fontSize: 15,
                                          fontWeight: item.isUnread
                                              ? FontWeight.w700
                                              : FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      item.timeLabel,
                                      style: TextStyle(
                                        color: item.isUnread
                                            ? const Color(0xFF25D366)
                                            : const Color(0xFF8696A0),
                                        fontSize: 12,
                                        fontWeight: item.isUnread
                                            ? FontWeight.w600
                                            : FontWeight.w400,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  item.subtitle,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Color(0xFF8696A0),
                                    fontSize: 13.5,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF202C33),
                                        borderRadius: BorderRadius.circular(999),
                                      ),
                                      child: Text(
                                        item.module,
                                        style: const TextStyle(
                                          color: Color(0xFFE9EDEF),
                                          fontSize: 11,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                    const Spacer(),
                                    if (item.isUnread)
                                      Container(
                                        width: 9,
                                        height: 9,
                                        decoration: const BoxDecoration(
                                          color: Color(0xFF25D366),
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}
