// D:/matrixsphere/lib/presentations/features/messages/widgets/messages_body.dart
import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shared_services/shared_services.dart';

import 'user_chats_sync.dart';

class MessangerBody extends StatefulWidget {
  final String chatId;
  final String? peerId;
  final String? peerName;
  final String? currentUserId;
  final String? currentUserName;

  const MessangerBody({
    super.key,
    required this.chatId,
    this.peerId,
    this.peerName,
    this.currentUserId,
    this.currentUserName,
  });

  @override
  State<MessangerBody> createState() => _MessangerBodyState();
}

class _MessangerBodyState extends State<MessangerBody> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  late final String _messagesPath;
  late final Stream<List<Map<String, dynamic>>> _messagesStream;
  late final String _myUid;
  late final String _myName;

  bool _isSending = false;
  String? _lastReportedErrorKey;
  bool _isStreamReady = false;

  @override
  void initState() {
    super.initState();
    final authUser = FirebaseAuth.instance.currentUser;
    _myUid =
        (widget.currentUserId?.trim().isNotEmpty == true
            ? widget.currentUserId!.trim()
            : authUser?.uid) ??
        'guest_user';
    _myName = (widget.currentUserName?.trim().isNotEmpty == true
        ? widget.currentUserName!.trim()
        : (authUser?.displayName?.trim().isNotEmpty == true
              ? authUser!.displayName!.trim()
              : 'Pengguna'));

    _messagesPath = 'chats/${widget.chatId}/messages';
    unawaited(_initChatStream());
  }

  Future<void> _initChatStream() async {
    await _ensureParticipantsNode();
    if (!mounted) return;
    setState(() {
      _messagesStream = rtdbService.watchList<Map<String, dynamic>>(
        _messagesPath,
        fromMap: (json, key) => <String, dynamic>{...json, 'id': key},
      );
      _isStreamReady = true;
    });
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _ensureParticipantsNode() async {
    final text = _messageController.text.trim();
    if (text.isEmpty || _isSending) return;

    setState(() => _isSending = true);
    _messageController.clear();

    try {
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      await rtdbService.pushData(_messagesPath, <String, dynamic>{
        'senderId': _myUid,
        'senderName': _myName,
        'text': text,
        'createdAt': nowMs,
      });

      await UserChatsSync.syncLastMessage(
        chatId: widget.chatId,
        myUid: _myUid,
        myName: _myName,
        text: text,
        updatedAtMs: nowMs,
        peerId: widget.peerId,
        peerName: widget.peerName,
      );

      _scrollToBottom();
    } catch (e, stack) {
      unawaited(
        UnifiedService.instance.recordCrash(
          app: MatrixAppSource.shopSphere,
          error: e,
          stackTrace: stack,
          reason: 'MessangerBody._ensureParticipantsNode_error',
          fatal: false,
          extra: {'path': 'chats/${widget.chatId}/participants'},
        ),
      );
    }
  }

  void _reportErrorOnce(Object error, StackTrace? stackTrace) {
    final errorKey = '${error.toString()}|${stackTrace?.toString() ?? ''}';
    if (_lastReportedErrorKey == errorKey) return;
    _lastReportedErrorKey = errorKey;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(
        UnifiedService.instance.recordCrash(
          app: MatrixAppSource.shopSphere,
          error: error,
          stackTrace: stackTrace,
          reason: 'MessangerBody.watchMessages_error',
          fatal: false,
          extra: {'path': _messagesPath},
        ),
      );
    });
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    });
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

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty || _isSending) return;

    setState(() => _isSending = true);
    _messageController.clear();

    try {
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      await rtdbService.pushData(_messagesPath, <String, dynamic>{
        'senderId': _myUid,
        'senderName': _myName,
        'text': text,
        'createdAt': nowMs,
      });
      _scrollToBottom();
    } catch (e, stack) {
      _messageController.text = text;
      unawaited(
        UnifiedService.instance.recordCrash(
          app: MatrixAppSource.shopSphere,
          error: e,
          stackTrace: stack,
          reason: 'MessangerBody._sendMessage_error',
          fatal: false,
          extra: {'path': _messagesPath},
        ),
      );
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Gagal mengirim pesan: $e')));
      }
    } finally {
      if (mounted) {
        setState(() => _isSending = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final peerTitle = widget.peerName?.trim().isNotEmpty == true
        ? widget.peerName!.trim()
        : 'Obrolan';

    return SafeArea(
      child: Column(
        children: [
          // Header lawan bicara
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: colorScheme.surface,
              border: Border(
                bottom: BorderSide(color: colorScheme.outlineVariant),
              ),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: colorScheme.primaryContainer,
                  foregroundColor: colorScheme.primary,
                  child: Text(
                    peerTitle.substring(0, 1).toUpperCase(),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        peerTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'ID Ruang: ${widget.chatId}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Daftar pesan real-time dua arah
          Expanded(
            child: !_isStreamReady
                ? const Center(child: CircularProgressIndicator())
                : StreamBuilder<List<Map<String, dynamic>>>(
                    stream: _messagesStream,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting &&
                          !snapshot.hasData) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      if (snapshot.hasError) {
                        _reportErrorOnce(snapshot.error!, snapshot.stackTrace);
                        return Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(
                              'Gagal memuat pesan: ${snapshot.error}',
                              textAlign: TextAlign.center,
                            ),
                          ),
                        );
                      }

                      if (snapshot.hasData) {
                        _lastReportedErrorKey = null;
                      }

                      final messages =
                          <Map<String, dynamic>>[
                            ...(snapshot.data ??
                                const <Map<String, dynamic>>[]),
                          ]..sort(
                            (a, b) => _parseTimestamp(
                              a['createdAt'],
                            ).compareTo(_parseTimestamp(b['createdAt'])),
                          );

                      if (messages.isEmpty) {
                        return Center(
                          child: Text(
                            'Belum ada pesan./nMulai obrolan dengan $peerTitle.',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        );
                      }

                      _scrollToBottom();

                      return ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.all(16),
                        itemCount: messages.length,
                        itemBuilder: (context, index) {
                          final msg = messages[index];
                          final senderId = msg['senderId']?.toString() ?? '';
                          final isMe = senderId == _myUid;
                          final senderName =
                              msg['senderName']?.toString().trim().isNotEmpty ==
                                  true
                              ? msg['senderName'].toString().trim()
                              : (isMe ? _myName : peerTitle);
                          final text = msg['text']?.toString() ?? '';
                          final timeLabel = _formatTime(
                            _parseTimestamp(msg['createdAt']),
                          );

                          return Align(
                            alignment: isMe
                                ? Alignment.centerRight
                                : Alignment.centerLeft,
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              constraints: BoxConstraints(
                                maxWidth:
                                    MediaQuery.of(context).size.width * 0.76,
                              ),
                              decoration: BoxDecoration(
                                color: isMe
                                    ? colorScheme.primary
                                    : colorScheme.surfaceContainerHighest,
                                borderRadius: BorderRadius.only(
                                  topLeft: const Radius.circular(14),
                                  topRight: const Radius.circular(14),
                                  bottomLeft: Radius.circular(isMe ? 14 : 4),
                                  bottomRight: Radius.circular(isMe ? 4 : 14),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: isMe
                                    ? CrossAxisAlignment.end
                                    : CrossAxisAlignment.start,
                                children: [
                                  if (!isMe)
                                    Padding(
                                      padding: const EdgeInsets.only(bottom: 2),
                                      child: Text(
                                        senderName,
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                              fontWeight: FontWeight.bold,
                                              color: colorScheme.primary,
                                            ),
                                      ),
                                    ),
                                  Text(
                                    text,
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: isMe
                                          ? colorScheme.onPrimary
                                          : colorScheme.onSurface,
                                    ),
                                  ),
                                  if (timeLabel.isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      timeLabel,
                                      style: theme.textTheme.labelSmall
                                          ?.copyWith(
                                            fontSize: 10,
                                            color: isMe
                                                ? colorScheme.onPrimary
                                                      .withValues(alpha: 0.75)
                                                : colorScheme.onSurfaceVariant,
                                          ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
          ),

          // Input kirim pesan
          Container(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
            decoration: BoxDecoration(
              color: colorScheme.surface,
              border: Border(
                top: BorderSide(color: colorScheme.outlineVariant),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    textInputAction: TextInputAction.send,
                    minLines: 1,
                    maxLines: 4,
                    onSubmitted: (_) => unawaited(_sendMessage()),
                    decoration: InputDecoration(
                      hintText: 'Tulis pesan...',
                      filled: true,
                      fillColor: colorScheme.surfaceContainerHighest.withValues(
                        alpha: 0.45,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(22),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: _isSending
                      ? null
                      : () => unawaited(_sendMessage()),
                  icon: _isSending
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.send_rounded),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
