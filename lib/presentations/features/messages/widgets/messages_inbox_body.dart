import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shared_services/shared_services.dart';

import 'messages_body.dart';

class MessagesInboxBody extends StatefulWidget {
  final String? currentUserId;
  final String? currentUserName;

  const MessagesInboxBody({
    super.key,
    this.currentUserId,
    this.currentUserName,
  });

  @override
  State<MessagesInboxBody> createState() => _MessagesInboxBodyState();
}

class _MessagesInboxBodyState extends State<MessagesInboxBody> {
  late final String _myUid;
  late final String _myName;
  late final Stream<List<Map<String, dynamic>>> _inboxStream;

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

    _inboxStream = rtdbService.watchList<Map<String, dynamic>>(
      'user_chats/$_myUid',
      fromMap: (json, key) => <String, dynamic>{...json, 'chatId': key},
    );
  }

  int _parseTimestamp(dynamic raw) {
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    if (raw is String) return int.tryParse(raw) ?? 0;
    return 0;
  }

  String _formatTime(int millis) {
    if (millis <= 0) return '';
    final dt = DateTime.fromMillisecondsSinceEpoch(millis);
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  void _openChat(BuildContext context, Map<String, dynamic> item) {
    final chatId = item['chatId']?.toString() ?? '';
    final peerId = item['peerId']?.toString();
    final peerName = item['peerName']?.toString().trim().isNotEmpty == true
        ? item['peerName'].toString().trim()
        : 'Obrolan';

    if (chatId.isEmpty) return;

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(title: Text(peerName)),
          body: MessangerBody(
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _inboxStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Gagal memuat daftar pesan: ${snapshot.error}',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }

        final chats = <Map<String, dynamic>>[
          ...(snapshot.data ?? const <Map<String, dynamic>>[]),
        ]..sort(
            (a, b) => _parseTimestamp(b['updatedAt'])
                .compareTo(_parseTimestamp(a['updatedAt'])),
          );

        if (chats.isEmpty) {
          return Center(
            child: Text(
              'Belum ada pesan masuk.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.symmetric(vertical: 8),
          itemCount: chats.length,
          separatorBuilder: (_, _) => Divider(
            height: 1,
            indent: 72,
            color: colorScheme.outlineVariant.withValues(alpha: 0.4),
          ),
          itemBuilder: (context, index) {
            final item = chats[index];
            final peerName =
                item['peerName']?.toString().trim().isNotEmpty == true
                    ? item['peerName'].toString().trim()
                    : 'Obrolan';
            final lastMessage = item['lastMessage']?.toString().trim() ?? '';
            final timeLabel = _formatTime(_parseTimestamp(item['updatedAt']));

            return ListTile(
              onTap: () => _openChat(context, item),
              leading: CircleAvatar(
                backgroundColor: colorScheme.primaryContainer,
                foregroundColor: colorScheme.primary,
                child: Text(
                  peerName.substring(0, 1).toUpperCase(),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              title: Text(
                peerName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              subtitle: Text(
                lastMessage.isEmpty ? 'Ketuk untuk membuka pesan' : lastMessage,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              trailing: Text(
                timeLabel,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            );
          },
        );
      },
    );
  }
}
