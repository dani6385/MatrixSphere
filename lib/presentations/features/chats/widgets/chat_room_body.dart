import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shared_services/shared_services.dart';

class ChatRoomBody extends StatefulWidget {
  final String chatId;
  final String? peerId;
  final String? peerName;
  final String? currentUserId;
  final String? currentUserName;

  /// `'direct'` (user↔user) atau `'shop_order'` (pembeli↔pekerja toko dalam 1 ruang).
  final String chatType;
  final String? shopId;
  final String? orderId;
  final String? buyerUid;
  final String? assignedWorkerUid;
  final String? assignedWorkerName;

  /// Jika `true`, ruang chat hanya dapat dipantau (read-only).
  final bool readOnly;

  const ChatRoomBody({
    super.key,
    required this.chatId,
    this.peerId,
    this.peerName,
    this.currentUserId,
    this.currentUserName,
    this.chatType = 'direct',
    this.shopId,
    this.orderId,
    this.buyerUid,
    this.assignedWorkerUid,
    this.assignedWorkerName,
    this.readOnly = false,
  });

  @override
  State<ChatRoomBody> createState() => _ChatRoomBodyState();
}

class _ChatRoomBodyState extends State<ChatRoomBody> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  late final String _myUid;
  late final String _myName;
  late final Stream<List<Map<String, dynamic>>> _chatRoomStream;

  bool _isSending = false;
  int _lastMessageCount = -1;

  @override
  void initState() {
    super.initState();
    final user = FirebaseAuth.instance.currentUser;
    _myUid =
        (widget.currentUserId?.trim().isNotEmpty == true
            ? widget.currentUserId!.trim()
            : user?.uid) ??
        'guest_user';
    _myName = (widget.currentUserName?.trim().isNotEmpty == true
        ? widget.currentUserName!.trim()
        : (user?.displayName?.trim().isNotEmpty == true
              ? user!.displayName!.trim()
              : 'Pengguna'));

    _chatRoomStream = rtdbService.watchList<Map<String, dynamic>>(
      'chats/rooms/${widget.chatId}/messages',
      fromMap: (json, key) => <String, dynamic>{
        ...Map<String, dynamic>.from(json),
        'messageId': key,
      },
    );
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  int _parseTimestamp(dynamic raw) {
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    if (raw is String) return int.tryParse(raw) ?? 0;
    return 0;
  }

  String _formatClock(int millis) {
    if (millis <= 0) return '';
    final dt = DateTime.fromMillisecondsSinceEpoch(millis);
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  void _scheduleScrollToBottom(int count) {
    if (count == _lastMessageCount) return;
    _lastMessageCount = count;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    });
  }

  bool get _isShopOrderChat =>
      widget.chatType == 'shop_order' &&
      (widget.shopId?.trim().isNotEmpty == true);

  bool get _isAssignedWorker {
    final workerUid = widget.assignedWorkerUid?.trim() ?? '';
    return workerUid.isNotEmpty && _myUid == workerUid;
  }

  bool get _isBuyer {
    final buyerUid = widget.buyerUid?.trim() ?? '';
    return buyerUid.isNotEmpty && _myUid == buyerUid;
  }

  bool get _canSendMessage {
    if (widget.readOnly) return false;
    if (_isShopOrderChat) {
      return _isBuyer || _isAssignedWorker;
    }
    return true;
  }

  String get _senderRole {
    if (_isShopOrderChat) {
      if (_isBuyer) return 'buyer';
      if (_isAssignedWorker) return 'worker';
    }
    return 'user';
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty || _isSending) return;

    if (!_canSendMessage) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Mode pantau: hanya pembeli dan pekerja pengambil order '
            'yang dapat mengirim pesan.',
          ),
        ),
      );
      return;
    }

    if (_myUid == 'guest_user') {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Silakan login untuk mengirim pesan.')),
      );
      return;
    }

    setState(() => _isSending = true);
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final messageId = 'msg_${nowMs}_$_myUid';
    final shopId = widget.shopId?.trim() ?? '';
    final orderId = widget.orderId?.trim() ?? '';

    final payload = <String, dynamic>{
      'senderId': _myUid,
      'senderName': _myName,
      'senderRole': _senderRole,
      if (_isShopOrderChat) 'shopId': shopId,
      if (_isShopOrderChat && orderId.isNotEmpty) 'orderId': orderId,
      'text': text,
      'createdAt': nowMs,
      'type': 'text',
    };

    try {
      await rtdbService.updateData(
        'chats/rooms/${widget.chatId}/messages/$messageId',
        payload,
      );

      final mySummary = <String, dynamic>{
        'chatType': widget.chatType,
        if (_isShopOrderChat) 'shopId': shopId,
        if (_isShopOrderChat && orderId.isNotEmpty) 'orderId': orderId,
        if (_isShopOrderChat && (widget.assignedWorkerUid?.isNotEmpty == true))
          'assignedWorkerUid': widget.assignedWorkerUid!.trim(),
        if (_isShopOrderChat && (widget.assignedWorkerName?.isNotEmpty == true))
          'assignedWorkerName': widget.assignedWorkerName!.trim(),
        'peerId': widget.peerId ?? '',
        'peerName': (widget.peerName?.trim().isNotEmpty == true)
            ? widget.peerName!.trim()
            : 'Obrolan',
        'lastSenderName': _myName,
        'lastMessage': text,
        'updatedAt': nowMs,
        'unreadCount': 0,
      };
      await rtdbService.updateData(
        'chats/user_chats/$_myUid/${widget.chatId}',
        mySummary,
      );

      final peerId = (widget.peerId ?? '').trim();
      if (peerId.isNotEmpty && peerId != _myUid) {
        final existingPeerChat = await rtdbService.getMap(
          'chats/user_chats/$peerId/${widget.chatId}',
        );
        final prevUnread = existingPeerChat?['unreadCount'];
        final nextUnread = (prevUnread is num ? prevUnread.toInt() : 0) + 1;

        await rtdbService.updateData(
          'chats/user_chats/$peerId/${widget.chatId}',
          <String, dynamic>{
            'chatType': widget.chatType,
            if (_isShopOrderChat) 'shopId': shopId,
            if (_isShopOrderChat && orderId.isNotEmpty) 'orderId': orderId,
            if (_isShopOrderChat &&
                (widget.assignedWorkerUid?.isNotEmpty == true))
              'assignedWorkerUid': widget.assignedWorkerUid!.trim(),
            if (_isShopOrderChat &&
                (widget.assignedWorkerName?.isNotEmpty == true))
              'assignedWorkerName': widget.assignedWorkerName!.trim(),
            'peerId': _myUid,
            'peerName': _isShopOrderChat && _isAssignedWorker
                ? '$_myName ($shopId)'
                : _myName,
            'lastSenderName': _myName,
            'lastMessage': text,
            'updatedAt': nowMs,
            'unreadCount': nextUnread,
          },
        );
      }

      if (_isShopOrderChat) {
        await rtdbService.updateData(
          'chats/shop_chats/$shopId/${widget.chatId}',
          <String, dynamic>{
            'chatId': widget.chatId,
            'shopId': shopId,
            if (orderId.isNotEmpty) 'orderId': orderId,
            if (widget.buyerUid?.trim().isNotEmpty == true)
              'buyerUid': widget.buyerUid!.trim(),
            if (widget.assignedWorkerUid?.trim().isNotEmpty == true)
              'assignedWorkerUid': widget.assignedWorkerUid!.trim(),
            if (widget.assignedWorkerName?.trim().isNotEmpty == true)
              'assignedWorkerName': widget.assignedWorkerName!.trim(),
            'lastSenderName': _myName,
            'lastSenderRole': _senderRole,
            'lastMessage': text,
            'updatedAt': nowMs,
          },
        );
      }

      _messageController.clear();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal mengirim pesan: $e')));
    } finally {
      if (mounted) {
        setState(() => _isSending = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;

    return ColoredBox(
      color: const Color(0xFF0B141A),
      child: Column(
        children: [
          if (_isShopOrderChat)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              color: const Color(0xFF1F2C34),
              child: Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    'Toko: ${widget.shopId}',
                    style: const TextStyle(
                      color: Color(0xFF53BDEB),
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (widget.orderId?.trim().isNotEmpty == true)
                    Text(
                      '• Order: ${widget.orderId}',
                      style: const TextStyle(
                        color: Color(0xFFAEBAC1),
                        fontSize: 11.5,
                      ),
                    ),
                  if (widget.assignedWorkerName?.trim().isNotEmpty == true)
                    Text(
                      '• Pekerja: ${widget.assignedWorkerName}',
                      style: const TextStyle(
                        color: Color(0xFF25D366),
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                ],
              ),
            ),
          Expanded(
            child: StreamBuilder<List<Map<String, dynamic>>>(
              stream: _chatRoomStream,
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
                        'Gagal memuat pesan: ${snapshot.error}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Color(0xFFE9EDEF)),
                      ),
                    ),
                  );
                }

                final messages =
                    <Map<String, dynamic>>[
                      ...(snapshot.data ?? const <Map<String, dynamic>>[]),
                    ]..sort(
                      (a, b) => _parseTimestamp(
                        a['createdAt'],
                      ).compareTo(_parseTimestamp(b['createdAt'])),
                    );

                _scheduleScrollToBottom(messages.length);

                if (messages.isEmpty) {
                  return const Center(
                    child: Text(
                      'Belum ada pesan. Kirim pesan pertama untuk memulai.',
                      style: TextStyle(color: Color(0xFF8696A0)),
                    ),
                  );
                }

                return ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 16),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final msg = messages[index];
                    final senderId = msg['senderId']?.toString() ?? '';
                    final isMine = senderId == _myUid;
                    final senderName =
                        msg['senderName']?.toString().trim() ?? '';
                    final senderRole =
                        msg['senderRole']?.toString().trim().toLowerCase() ?? '';
                    final roleLabel = switch (senderRole) {
                      'worker' => 'Pekerja',
                      'buyer' => 'Pembeli',
                      _ => '',
                    };
                    final headerText = roleLabel.isNotEmpty
                        ? (senderName.isNotEmpty
                            ? '$senderName ($roleLabel)'
                            : roleLabel)
                        : senderName;
                    final text = msg['text']?.toString() ?? '';
                    final timeText = _formatClock(
                      _parseTimestamp(msg['createdAt']),
                    );

                    return Align(
                      alignment: isMine
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: Container(
                        constraints: BoxConstraints(
                          maxWidth: MediaQuery.sizeOf(context).width * 0.78,
                        ),
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
                        decoration: BoxDecoration(
                          color: isMine
                              ? const Color(0xFF005C4B)
                              : const Color(0xFF202C33),
                          borderRadius: BorderRadius.only(
                            topLeft: const Radius.circular(14),
                            topRight: const Radius.circular(14),
                            bottomLeft: Radius.circular(isMine ? 14 : 4),
                            bottomRight: Radius.circular(isMine ? 4 : 14),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: isMine
                              ? CrossAxisAlignment.end
                              : CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if ((!isMine || _isShopOrderChat) &&
                                headerText.isNotEmpty) ...[
                              Text(
                                headerText,
                                style: const TextStyle(
                                  color: Color(0xFF53BDEB),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 2),
                            ],
                            Text(
                              text,
                              style: const TextStyle(
                                color: Color(0xFFE9EDEF),
                                fontSize: 15,
                                height: 1.35,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  timeText,
                                  style: const TextStyle(
                                    color: Color(0xFFAEBAC1),
                                    fontSize: 11,
                                  ),
                                ),
                                if (isMine) ...[
                                  const SizedBox(width: 4),
                                  const Icon(
                                    Icons.done_all_rounded,
                                    size: 14,
                                    color: Color(0xFF53BDEB),
                                  ),
                                ],
                              ],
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

          // Input bar bawah (atau banner read-only saat mode pantau admin seller)
          if (!_canSendMessage)
            Container(
              width: double.infinity,
              color: const Color(0xFF1F2C34),
              padding: EdgeInsets.fromLTRB(14, 12, 14, bottomInset + 12),
              child: Row(
                children: [
                  const Icon(
                    Icons.visibility_outlined,
                    size: 18,
                    color: Color(0xFFAEBAC1),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      widget.assignedWorkerName?.trim().isNotEmpty == true
                          ? 'Mode Pantau — hanya pembeli dan pekerja '
                              '"${widget.assignedWorkerName}" yang dapat mengirim pesan.'
                          : 'Mode Pantau — belum ada pekerja yang mengambil order ini.',
                      style: const TextStyle(
                        color: Color(0xFFAEBAC1),
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            Container(
              color: const Color(0xFF0B141A),
              padding: EdgeInsets.fromLTRB(10, 6, 10, bottomInset + 10),
              child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    textInputAction: TextInputAction.send,
                    minLines: 1,
                    maxLines: 4,
                    onSubmitted: (_) => unawaited(_sendMessage()),
                    style: const TextStyle(
                      color: Color(0xFFE9EDEF),
                      fontSize: 15,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Ketik pesan',
                      hintStyle: const TextStyle(color: Color(0xFF8696A0)),
                      filled: true,
                      fillColor: const Color(0xFF202C33),
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 11,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 46,
                  height: 46,
                  child: FloatingActionButton(
                    heroTag: 'send_message_fab_${widget.chatId}',
                    elevation: 0,
                    backgroundColor: const Color(0xFF25D366),
                    foregroundColor: const Color(0xFF0B141A),
                    onPressed: _isSending
                        ? null
                        : () => unawaited(_sendMessage()),
                    child: _isSending
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: Color(0xFF0B141A),
                            ),
                          )
                        : const Icon(Icons.send_rounded, size: 20),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
