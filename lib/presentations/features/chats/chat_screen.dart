import 'package:flutter/material.dart';

import 'widgets/chat_appbar.dart';
import 'widgets/chat_body.dart';

class ChatScreen extends StatelessWidget {
  const ChatScreen({super.key});

  static const _sampleThreads = [
    ChatThreadItem(
      id: '1',
      name: 'FORCEAWAKEN',
      lastMessage: 'S) Spina R31 N...',
      timeLabel: '',
      avatarUrl: '',
      isGroup: true,
      hasMentionBadge: true,
      unreadCount: 222,
    ),
    ChatThreadItem(
      id: '2',
      name: 'Sarpras Baru',
      senderPrefix: 'Kakang Firman',
      lastMessage: '12 foto',
      messageKind: ChatMessageKind.photo,
      timeLabel: '22.28',
      avatarUrl: '',
      isGroup: true,
    ),
    ChatThreadItem(
      id: '3',
      name: 'Tim Lapangan Pompa',
      senderPrefix: 'Budi',
      lastMessage: 'Cek tekanan RS485 selesai',
      messageKind: ChatMessageKind.video,
      timeLabel: '21.36',
      avatarUrl: '',
      isGroup: true,
      isFavorite: true,
      unreadCount: 166,
    ),
    ChatThreadItem(
      id: '4',
      name: 'F Mamah',
      lastMessage: 'mah moal balik warwk kneh tas dahar...',
      timeLabel: '19.41',
      avatarUrl: '',
      readStatus: ChatReadStatus.read,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B100D),
      appBar: const ChatAppBar(title: 'Chat'),
      body: ChatBody(
        threads: _sampleThreads,
        onThreadTap: (item) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Buka chat: ${item.name}')));
        },
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF25D366),
        foregroundColor: const Color(0xFF062011),
        onPressed: () {},
        child: const Icon(Icons.add_comment),
      ),
    );
  }
}
