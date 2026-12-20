import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shared_services/shared_services.dart';

import 'widgets/chat_appbar.dart';
import 'widgets/chat_body.dart';
import 'widgets/chat_room_body.dart';

class ChatScreen extends StatefulWidget {
  final String? currentUserId;
  final String? currentUserName;

  const ChatScreen({
    super.key,
    this.currentUserId,
    this.currentUserName,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _searchController = TextEditingController();

  ChatFilterType _selectedFilter = ChatFilterType.all;
  String _searchQuery = '';
  int _unreadCount = 0;
  int _groupCount = 0;

  late final String _myUid;
  late final String _myName;

  @override
  void initState() {
    super.initState();
    final user = FirebaseAuth.instance.currentUser;
    _myUid = (widget.currentUserId?.trim().isNotEmpty == true
            ? widget.currentUserId!.trim()
            : user?.uid) ??
        'guest_user';
    _myName = (widget.currentUserName?.trim().isNotEmpty == true
            ? widget.currentUserName!.trim()
            : (user?.displayName?.trim().isNotEmpty == true
                ? user!.displayName!.trim()
                : 'Pengguna'));
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openNewChatDialog() async {
    if (_myUid == 'guest_user') {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Silakan login terlebih dahulu.')),
      );
      return;
    }

    final peerIdController = TextEditingController();
    final peerNameController = TextEditingController();
    bool? created;
    String peerId = '';
    String peerName = 'Obrolan';

    try {
      created = await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            backgroundColor: const Color(0xFF1F2C34),
            title: const Text(
              'Obrolan Baru',
              style: TextStyle(color: Colors.white),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: peerIdController,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'UID Lawan Bicara',
                    labelStyle: TextStyle(color: Color(0xFF8696A0)),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: peerNameController,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'Nama (opsional)',
                    labelStyle: TextStyle(color: Color(0xFF8696A0)),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('Batal'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: const Text('Mulai'),
              ),
            ],
          );
        },
      );

      peerId = peerIdController.text.trim();
      peerName = peerNameController.text.trim().isNotEmpty
          ? peerNameController.text.trim()
          : 'Obrolan';
    } finally {
      peerIdController.dispose();
      peerNameController.dispose();
    }

    if (created != true || peerId.isEmpty || !mounted) return;

    final sortedIds = [_myUid, peerId]..sort();
    final chatId = '${sortedIds[0]}_${sortedIds[1]}';
    final nowMs = DateTime.now().millisecondsSinceEpoch;

    try {
      await rtdbService.updateData('chats/$chatId/participants', <String, dynamic>{
        _myUid: true,
        peerId: true,
      });
      await rtdbService.updateData('user_chats/$_myUid/$chatId', <String, dynamic>{
        'peerId': peerId,
        'peerName': peerName,
        'lastMessage': '',
        'updatedAt': nowMs,
        'unreadCount': 0,
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal membuat ruang obrolan: $e')),
      );
      return;
    }

    if (!mounted) return;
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
  }

  Future<void> _markAllRead() async {
    if (_myUid == 'guest_user') return;
    try {
      final chats = await rtdbService.getMap('user_chats/$_myUid');
      if (chats == null || chats.isEmpty) return;
      for (final chatId in chats.keys) {
        await rtdbService.updateData(
          'user_chats/$_myUid/$chatId',
          <String, dynamic>{'unreadCount': 0},
        );
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Semua pesan ditandai sudah dibaca')),
      );
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B141A),
      appBar: ChatAppBar(
        title: 'Messages',
        searchController: _searchController,
        onSearchChanged: (value) => setState(() => _searchQuery = value),
        selectedFilter: _selectedFilter,
        onFilterChanged: (filter) => setState(() => _selectedFilter = filter),
        unreadCount: _unreadCount,
        groupCount: _groupCount,
        onNewChat: () => unawaited(_openNewChatDialog()),
        onMarkAllRead: () => unawaited(_markAllRead()),
      ),
      body: ChatBody(
        currentUserId: _myUid,
        currentUserName: _myName,
        filter: _selectedFilter,
        searchQuery: _searchQuery,
        onUnreadCountChanged: (count) {
          if (_unreadCount != count && mounted) {
            setState(() => _unreadCount = count);
          }
        },
        onGroupCountChanged: (count) {
          if (_groupCount != count && mounted) {
            setState(() => _groupCount = count);
          }
        },
        onStartNewChat: () => unawaited(_openNewChatDialog()),
      ),
    );
  }
}
