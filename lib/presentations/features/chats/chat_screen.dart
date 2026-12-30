import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shared_services/shared_services.dart';

import 'widgets/chat_appbar.dart';
import 'widgets/chat_body.dart';
import 'widgets/contact_picker_sheet.dart';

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

    final selected = await ContactPickerSheet.show(
      context,
      ownerUid: _myUid,
      title: 'Pilih Kontak / Obrolan Baru',
      selectButtonLabel: 'Mulai Chat',
      showChatAction: false,
    );
    if (selected == null || !mounted) return;

    await openDirectChat(
      context,
      currentUserId: _myUid,
      currentUserName: _myName,
      peerId: selected.uid,
      peerName: selected.displayName,
    );
  }

  Future<void> _markAllRead() async {
    if (_myUid == 'guest_user') return;
    try {
      final chats = await rtdbService.getMap('chats/user_chats/$_myUid');
      if (chats == null || chats.isEmpty) return;
      for (final chatId in chats.keys) {
        await rtdbService.updateData(
          'chats/user_chats/$_myUid/$chatId',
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
