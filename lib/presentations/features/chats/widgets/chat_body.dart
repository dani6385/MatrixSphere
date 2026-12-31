import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shared_services/shared_services.dart';
import 'package:shared_ui/shared_ui.dart';

import 'chat_appbar.dart';
import 'chat_room_body.dart';

class ChatBody extends StatefulWidget {
  final String? currentUserId;
  final String? currentUserName;
  final ChatFilterType filter;
  final String searchQuery;
  final ValueChanged<int>? onUnreadCountChanged;
  final ValueChanged<int>? onGroupCountChanged;
  final VoidCallback? onStartNewChat;

  const ChatBody({
    super.key,
    this.currentUserId,
    this.currentUserName,
    this.filter = ChatFilterType.all,
    this.searchQuery = '',
    this.onUnreadCountChanged,
    this.onGroupCountChanged,
    this.onStartNewChat,
  });

  @override
  State<ChatBody> createState() => _ChatBodyState();
}

class _ChatBodyState extends State<ChatBody> {
  late final String _myUid;
  late final String _myName;
  late final Stream<List<Map<String, dynamic>>> _chatsStream;

  int _lastUnreadCount = -1;
  int _lastGroupCount = -1;

  @override
  void initState() {
    super.initState();
    final authUser = FirebaseAuth.instance.currentUser;
    _myUid = (widget.currentUserId?.trim().isNotEmpty == true
            ? widget.currentUserId!.trim()
            : authUser?.uid) ??
        'guest_user';
    _myName = (widget.currentUserName?.trim().isNotEmpty == true
            ? widget.currentUserName!.trim()
            : (authUser?.displayName?.trim().isNotEmpty == true
                ? authUser!.displayName!.trim()
                : 'Pengguna'));

    _chatsStream = rtdbService.watchList<Map<String, dynamic>>(
      'chats/user_chats/$_myUid',
      fromMap: (json, key) => <String, dynamic>{
        ...Map<String, dynamic>.from(json),
        'chatId': key,
      },
    );
  }

  int _parseTimestamp(dynamic raw) {
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    if (raw is String) return int.tryParse(raw) ?? 0;
    return 0;
  }

  int _parseInt(dynamic raw) {
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    if (raw is String) return int.tryParse(raw) ?? 0;
    return 0;
  }

  String _formatClock(int millis) {
    if (millis <= 0) return '';
    final dt = DateTime.fromMillisecondsSinceEpoch(millis);
    final now = DateTime.now();
    final sameDay =
        dt.year == now.year && dt.month == now.month && dt.day == now.day;
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    if (sameDay) return '$hh:$mm';
    final dd = dt.day.toString().padLeft(2, '0');
    final mo = dt.month.toString().padLeft(2, '0');
    return '$dd/$mo';
  }

  void _notifyCounters(List<Map<String, dynamic>> allChats) {
    var unread = 0;
    var groups = 0;
    for (final item in allChats) {
      if (_parseInt(item['unreadCount']) > 0) unread++;
      if (item['isGroup'] == true) groups++;
    }

    if (unread != _lastUnreadCount || groups != _lastGroupCount) {
      _lastUnreadCount = unread;
      _lastGroupCount = groups;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        widget.onUnreadCountChanged?.call(unread);
        widget.onGroupCountChanged?.call(groups);
      });
    }
  }

  Future<void> _openChat(Map<String, dynamic> item) async {
    final chatId = (item['chatId']?.toString() ?? '').trim();
    if (chatId.isEmpty || !mounted) return;

    final peerId = item['peerId']?.toString();
    final peerName = item['peerName']?.toString().trim().isNotEmpty == true
        ? item['peerName'].toString().trim()
        : 'Obrolan';

    if (_myUid != 'guest_user') {
      unawaited(
        rtdbService
            .updateData('chats/user_chats/$_myUid/$chatId', {'unreadCount': 0})
            .catchError((_) {}),
      );
    }

    try {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => Scaffold(
            backgroundColor: const Color(0xFF0B141A),
            appBar: AppBar(
              backgroundColor: const Color(0xFF0B141A),
              foregroundColor: Colors.white,
              title: Text(peerName),
            ),
            body: ChatRoomBody(
              chatId: chatId,
              peerId: peerId,
              peerName: peerName,
              currentUserId: _myUid,
              currentUserName: _myName,
            ),
          ),
        ),
      );
    } catch (e) {
      debugPrint('Gagal membuka percakapan $chatId:$e');
      if (!mounted) return;
      showCenterSnackBar(
        context,
        'Gagal membuka percakapan: $e',
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final query = widget.searchQuery.trim().toLowerCase();
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;

    return Stack(
      children: [
        ColoredBox(
          color: const Color(0xFF0B141A),
          child: StreamBuilder<List<Map<String, dynamic>>>(
            stream: _chatsStream,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting &&
                  !snapshot.hasData) {
                return const Center(
                  child: CircularProgressIndicator(color: Color(0xFF25D366)),
                );
              }

              if (snapshot.hasError) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'Gagal memuat daftar pesan: ${snapshot.error}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Color(0xFFE9EDEF)),
                    ),
                  ),
                );
              }

              final allChats = <Map<String, dynamic>>[
                ...(snapshot.data ?? const <Map<String, dynamic>>[]),
              ]..sort(
                  (a, b) => _parseTimestamp(b['updatedAt'])
                      .compareTo(_parseTimestamp(a['updatedAt'])),
                );

              _notifyCounters(allChats);

              final filtered = allChats.where((item) {
                final unread = _parseInt(item['unreadCount']);
                final isFavorite = item['isFavorite'] == true;
                final isGroup = item['isGroup'] == true;

                final matchFilter = switch (widget.filter) {
                  ChatFilterType.all => true,
                  ChatFilterType.unread => unread > 0,
                  ChatFilterType.favorites => isFavorite,
                  ChatFilterType.groups => isGroup,
                };
                if (!matchFilter) return false;

                if (query.isEmpty) return true;
                final name = (item['peerName'] ?? '').toString().toLowerCase();
                final lastMsg =
                    (item['lastMessage'] ?? '').toString().toLowerCase();
                return name.contains(query) || lastMsg.contains(query);
              }).toList();

              if (filtered.isEmpty) {
                return const Center(
                  child: Text(
                    'Tidak ada pesan yang cocok.',
                    style: TextStyle(color: Color(0xFF8696A0)),
                  ),
                );
              }

              return ListView.builder(
                padding: EdgeInsets.only(top: 4, bottom: bottomInset + 96),
                itemCount: filtered.length,
                itemBuilder: (context, index) {
                  final item = filtered[index];
                  final peerName =
                      item['peerName']?.toString().trim().isNotEmpty == true
                          ? item['peerName'].toString().trim()
                          : 'Obrolan';
                  final lastSender =
                      item['lastSenderName']?.toString().trim() ?? '';
                  final lastMessage =
                      item['lastMessage']?.toString().trim().isNotEmpty == true
                          ? item['lastMessage'].toString().trim()
                          : 'Ketuk untuk membuka pesan';
                  final unread = _parseInt(item['unreadCount']);
                  final timeText =
                      _formatClock(_parseTimestamp(item['updatedAt']));
                  final avatarUrl = item['avatarUrl']?.toString().trim() ?? '';
                  final isGroup = item['isGroup'] == true;

                  return InkWell(
                    onTap: () => unawaited(_openChat(item)),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 26,
                            backgroundColor: const Color(0xFF202C33),
                            foregroundColor: const Color(0xFFE9EDEF),
                            backgroundImage: avatarUrl.isNotEmpty
                                ? NetworkImage(avatarUrl)
                                : null,
                            child: avatarUrl.isEmpty
                                ? Icon(
                                    isGroup ? Icons.groups_rounded : Icons.person,
                                    size: 24,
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
                                        peerName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Color(0xFFE9EDEF),
                                          fontSize: 16,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      timeText,
                                      style: TextStyle(
                                        color: unread > 0
                                            ? const Color(0xFF25D366)
                                            : const Color(0xFF8696A0),
                                        fontSize: 12,
                                        fontWeight: unread > 0
                                            ? FontWeight.w600
                                            : FontWeight.w400,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 3),
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        lastSender.isEmpty
                                            ? lastMessage
                                            : '$lastSender:$lastMessage',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Color(0xFF8696A0),
                                          fontSize: 14,
                                        ),
                                      ),
                                    ),
                                    if (unread > 0) ...[
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 7,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF25D366),
                                          borderRadius:
                                              BorderRadius.circular(999),
                                        ),
                                        child: Text(
                                          unread > 999 ? '999+' : '$unread',
                                          style: const TextStyle(
                                            color: Color(0xFF0B141A),
                                            fontSize: 11,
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
                },
              );
            },
          ),
        ),
        if (widget.onStartNewChat != null)
          Positioned(
            right: 16,
            bottom: bottomInset + 16,
            child: FloatingActionButton(
              backgroundColor: const Color(0xFF25D366),
              foregroundColor: const Color(0xFF0B141A),
              onPressed: widget.onStartNewChat,
              child: const Icon(Icons.chat_rounded),
            ),
          ),
      ],
    );
  }
}
