import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix_sphere/presentations/features/wallet/topup_verification_screen.dart';

import 'notification_appbar.dart';
import 'notification_data.dart';

class NotificationBody extends StatefulWidget {
  final NotificationFilterType filter;
  final String searchQuery;
  final ValueChanged<int>? onUnreadCountChanged;
  final ValueChanged<NotificationItem>? onItemTap;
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
  StreamSubscription<DatabaseEvent>? _notifSub;
  StreamSubscription<DatabaseEvent>? _financeSub;
  List<NotificationItem> _userItems = const <NotificationItem>[];
  List<NotificationItem> _financeItems = const <NotificationItem>[];
  List<NotificationItem> _items = const <NotificationItem>[];
  bool _isLoading = true;
  String? _errorMessage;

  String get _uid => FirebaseAuth.instance.currentUser?.uid.trim() ?? '';

  DatabaseReference? get _notifRef {
    final uid = _uid;
    if (uid.isEmpty) return null;
    return FirebaseDatabase.instance.ref('notifications/$uid');
  }

  bool _isFinanceItem(NotificationItem item) =>
      (item.sourcePath ?? '').startsWith('finance_notifications/');

  void _rebuildMergedItems() {
    final merged = <NotificationItem>[..._financeItems, ..._userItems];
    merged.sort((a, b) {
      if (a.isPinned != b.isPinned) return a.isPinned ? -1 : 1;
      return b.timestamp.compareTo(a.timestamp);
    });
    _items = merged;
  }

  @override
  void initState() {
    super.initState();
    _subscribeNotifications();
  }

  @override
  void dispose() {
    unawaited(_notifSub?.cancel());
    unawaited(_financeSub?.cancel());
    super.dispose();
  }

  void _subscribeNotifications() {
    final ref = _notifRef;
    if (ref == null) {
      setState(() {
        _isLoading = false;
        _userItems = const <NotificationItem>[];
        _financeItems = const <NotificationItem>[];
        _items = const <NotificationItem>[];
        _errorMessage = 'Sesi pengguna tidak ditemukan.';
      });
      _emitUnreadCount();
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    unawaited(_notifSub?.cancel());
    _notifSub = ref.onValue.listen(
      (event) {
        final raw = event.snapshot.value;
        final parsed = <NotificationItem>[];

        if (raw is Map) {
          raw.forEach((key, value) {
            if (value is Map) {
              parsed.add(
                NotificationItem.fromMap(id: key.toString(), map: value),
              );
            }
          });
        }

        if (!mounted) return;
        setState(() {
          _userItems = parsed;
          _rebuildMergedItems();
          _isLoading = false;
          _errorMessage = null;
        });
        _emitUnreadCount();
      },
      onError: (Object error) {
        if (!mounted) return;
        setState(() {
          _isLoading = false;
          _errorMessage = 'Gagal memuat notifikasi dari RTDB: $error';
        });
      },
    );

    // Notifikasi antrean top up khusus Divisi Keuangan (10/11/17/18/19).
    // Akan otomatis diam bila akun bukan tim keuangan (permission-denied).
    unawaited(_financeSub?.cancel());
    _financeSub = FirebaseDatabase.instance
        .ref('finance_notifications')
        .onValue
        .listen(
          (event) {
            final raw = event.snapshot.value;
            final parsed = <NotificationItem>[];
            if (raw is Map) {
              raw.forEach((key, value) {
                if (value is Map) {
                  final map = Map<dynamic, dynamic>.from(value);
                  map['sourcePath'] ??= 'finance_notifications/$key';
                  parsed.add(
                    NotificationItem.fromMap(
                      id: 'fin_$key',
                      map: map,
                    ),
                  );
                }
              });
            }
            if (!mounted) return;
            setState(() {
              _financeItems = parsed;
              _rebuildMergedItems();
            });
            _emitUnreadCount();
          },
          onError: (_) {
            if (!mounted || _financeItems.isEmpty) return;
            setState(() {
              _financeItems = const <NotificationItem>[];
              _rebuildMergedItems();
            });
            _emitUnreadCount();
          },
        );
  }

  @override
  void didUpdateWidget(covariant NotificationBody oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.markAllReadTick != oldWidget.markAllReadTick) {
      unawaited(_markAllAsRead());
    }

    if (widget.clearAllTick != oldWidget.clearAllTick) {
      unawaited(_clearAllNotifications());
    }
  }

  void _emitUnreadCount() {
    final unread = _items.where((e) => e.isUnread).length;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      widget.onUnreadCountChanged?.call(unread);
    });
  }

  Future<void> _markAsRead(NotificationItem item) async {
    if (item.isRead) return;

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    // Perbarui UI secara optimistis agar status selected/unread langsung hilang.
    setState(() {
      _items = _items
          .map(
            (e) => e.id == item.id
                ? e.copyWith(isRead: true, readAtMs: nowMs)
                : e,
          )
          .toList();
    });
    _emitUnreadCount();

    if (_isFinanceItem(item)) {
      final path = item.sourcePath!;
      try {
        await FirebaseDatabase.instance.ref(path).update(<String, Object?>{
          'isRead': true,
          'readAt': ServerValue.timestamp,
        });
      } catch (_) {}
      return;
    }

    final ref = _notifRef;
    if (ref == null) return;
    try {
      await ref.child(item.id).update(<String, Object?>{
        'isRead': true,
        'readAt': ServerValue.timestamp,
      });
    } catch (_) {
      // Abaikan bila gagal sementara; stream onValue akan menyinkronkan ulang.
    }
  }

  Future<void> _markAllAsRead() async {
    final unreadItems = _items.where((e) => e.isUnread).toList();
    if (unreadItems.isEmpty) return;

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    setState(() {
      _items = _items
          .map((e) => e.copyWith(isRead: true, readAtMs: nowMs))
          .toList();
    });
    _emitUnreadCount();

    final ref = _notifRef;
    try {
      final userUpdates = <String, Object?>{};
      for (final item in unreadItems) {
        if (_isFinanceItem(item)) {
          unawaited(
            FirebaseDatabase.instance
                .ref(item.sourcePath!)
                .update(<String, Object?>{
                  'isRead': true,
                  'readAt': ServerValue.timestamp,
                })
                .catchError((_) {}),
          );
        } else {
          userUpdates['${item.id}/isRead'] = true;
          userUpdates['${item.id}/readAt'] = ServerValue.timestamp;
        }
      }
      if (ref != null && userUpdates.isNotEmpty) {
        await ref.update(userUpdates);
      }
    } catch (_) {}
  }

  Future<void> _clearAllNotifications() async {
    if (_items.isEmpty) return;

    setState(() => _items = const <NotificationItem>[]);
    _emitUnreadCount();

    final ref = _notifRef;
    if (ref == null) return;
    try {
      await ref.remove();
    } catch (_) {}
  }

  Future<void> _handleTap(NotificationItem item) async {
    await _markAsRead(item);
    widget.onItemTap?.call(item.copyWith(isRead: true));

    if (_isFinanceItem(item) && mounted) {
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) => const TopupVerificationScreen(),
        ),
      );
      return;
    }

    final target = item.routeTarget?.trim() ?? '';
    if (target.isNotEmpty && mounted) {
      try {
        context.push(target);
      } catch (_) {}
    }
  }

  Future<void> _handleRefresh() async {
    final ref = _notifRef;
    if (ref == null) {
      _subscribeNotifications();
      return;
    }

    try {
      final snapshot = await ref.get();
      final raw = snapshot.value;
      final parsed = <NotificationItem>[];
      if (raw is Map) {
        raw.forEach((key, value) {
          if (value is Map) {
            parsed.add(
              NotificationItem.fromMap(id: key.toString(), map: value),
            );
          }
        });
      }
      parsed.sort((a, b) {
        if (a.isPinned != b.isPinned) return a.isPinned ? -1 : 1;
        return b.timestamp.compareTo(a.timestamp);
      });

      if (!mounted) return;
      setState(() {
        _items = parsed;
        _isLoading = false;
        _errorMessage = null;
      });
      _emitUnreadCount();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Gagal menyegarkan notifikasi: $e';
      });
    }
  }

  IconData _iconFor(NotificationCategory category) {
    switch (category) {
      case NotificationCategory.telemetry:
        return Icons.health_and_safety_rounded;
      case NotificationCategory.approval:
        return Icons.verified_user_rounded;
      case NotificationCategory.chat:
        return Icons.chat_bubble_rounded;
      case NotificationCategory.attendance:
        return Icons.access_time_rounded;
      case NotificationCategory.security:
        return Icons.security_rounded;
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
      case NotificationCategory.attendance:
        return const Color(0xFF34D399);
      case NotificationCategory.security:
        return const Color(0xFFA78BFA);
      case NotificationCategory.system:
        return const Color(0xFF53BDEB);
    }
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
              item.category == NotificationCategory.approval ||
              item.category == NotificationCategory.attendance ||
              item.category == NotificationCategory.security,
        NotificationFilterType.telemetry =>
          item.category == NotificationCategory.telemetry,
      };
      if (!matchesFilter) return false;

      if (query.isEmpty) return true;
      return item.title.toLowerCase().contains(query) ||
          item.body.toLowerCase().contains(query) ||
          item.module.toLowerCase().contains(query);
    }).toList();

    return Container(
      color: const Color(0xFF0B141A),
      child: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF25D366)),
            )
          : RefreshIndicator(
              color: const Color(0xFF25D366),
              backgroundColor: const Color(0xFF202C33),
              onRefresh: _handleRefresh,
              child: _errorMessage != null && _items.isEmpty
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(24),
                      children: [
                        const SizedBox(height: 120),
                        Center(
                          child: Text(
                            _errorMessage!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Color(0xFFFF8A80)),
                          ),
                        ),
                      ],
                    )
                  : filtered.isEmpty
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        const SizedBox(height: 160),
                        Center(
                          child: Text(
                            _items.isEmpty
                                ? 'Belum ada notifikasi.'
                                : 'Tidak ada notifikasi yang cocok.',
                            style: const TextStyle(color: Color(0xFF8696A0)),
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
                          onTap: () => unawaited(_handleTap(item)),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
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
                                  backgroundColor:
                                      accent.withValues(alpha: 0.16),
                                  child: Icon(
                                    _iconFor(item.category),
                                    color: accent,
                                    size: 22,
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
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
                                        item.body,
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
                                              borderRadius:
                                                  BorderRadius.circular(999),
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
