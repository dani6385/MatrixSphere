import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';
import 'package:shared_services/shared_services.dart';

import 'data/live_data.dart';
import 'data/live_detail_data.dart';
import 'widgets/live_detail_appbar.dart';
import 'widgets/live_detail_body.dart';

/// Halaman detail siaran langsung (live view) lengkap dengan percakapan
/// real-time dan pengiriman pesan ke RTDB `chats/live_rooms/$streamId/messages`.
class ShopLiveDetailScreen extends StatefulWidget {
  const ShopLiveDetailScreen({
    super.key,
    required this.item,
    this.onOpenCart,
  });

  final SellerLiveStreamItem item;
  final VoidCallback? onOpenCart;

  @override
  State<ShopLiveDetailScreen> createState() => _ShopLiveDetailScreenState();
}

class _ShopLiveDetailScreenState extends State<ShopLiveDetailScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseDatabase _db = FirebaseDatabase.instance;
  final UnifiedService _unifiedService = UnifiedService.instance;
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  StreamSubscription<DatabaseEvent>? _messagesSub;
  List<LiveChatMessage> _messages = const <LiveChatMessage>[];
  bool _isLoadingMessages = true;
  bool _isSending = false;
  String? _errorText;
  String? _resolvedDisplayName;
  String? _resolvedPhotoUrl;

  String get _messagesPath => LiveDetailData.messagesPath(widget.item.id);

  @override
  void initState() {
    super.initState();
    unawaited(
      _unifiedService
          .logScreenView(
            appKey: MatrixAppSource.shopSphere.key,
            appLabel: MatrixAppSource.shopSphere.label,
            screenName: 'shop_live_detail_screen',
            screenClass: 'ShopLiveDetailScreen',
          )
          .catchError((_) {}),
    );
    unawaited(_loadSenderProfile());
    _listenMessages();
  }

  @override
  void dispose() {
    unawaited(_messagesSub?.cancel());
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadSenderProfile() async {
    final user = _auth.currentUser;
    if (user == null) return;

    var name = user.displayName?.trim() ?? '';
    var photo = user.photoURL?.trim() ?? '';

    try {
      final profile = await rtdbService.getMap('users/${user.uid}');
      if (profile != null) {
        final rtdbName =
            (profile['displayName'] ?? profile['name'])?.toString().trim() ??
            '';
        final rtdbPhoto =
            (profile['photoUrl'] ?? profile['avatarUrl'])?.toString().trim() ??
            '';
        if (rtdbName.isNotEmpty) name = rtdbName;
        if (rtdbPhoto.isNotEmpty) photo = rtdbPhoto;
      }
    } catch (_) {}

    if (name.isEmpty) {
      name = user.isAnonymous ? 'Tamu Shop Sphere' : 'Pembeli';
    }

    if (!mounted) return;
    setState(() {
      _resolvedDisplayName = name;
      _resolvedPhotoUrl = photo.isEmpty ? null : photo;
    });
  }

  void _listenMessages() {
    final query = _db
        .ref(_messagesPath)
        .orderByChild('createdAt')
        .limitToLast(LiveDetailData.messageHistoryLimit);

    _messagesSub = query.onValue.listen(
      (event) {
        final raw = event.snapshot.value;
        final next = <LiveChatMessage>[];
        if (raw is Map) {
          raw.forEach((key, value) {
            if (value is Map) {
              next.add(LiveChatMessage.fromMap(value, key.toString()));
            }
          });
        }
        next.sort((a, b) => a.createdAtMs.compareTo(b.createdAtMs));

        if (!mounted) return;
        final shouldScroll =
            next.length > _messages.length || _isLoadingMessages;
        setState(() {
          _messages = next;
          _isLoadingMessages = false;
          _errorText = null;
        });

        if (shouldScroll) {
          _scrollToBottom();
        }
      },
      onError: (Object error) {
        if (!mounted) return;
        setState(() {
          _isLoadingMessages = false;
          _errorText = 'Gagal memuat percakapan live: $error';
        });
      },
    );
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _sendMessage([String? overrideText]) async {
    if (_isSending) return;
    final text = (overrideText ?? _messageController.text).trim();
    if (text.isEmpty) return;

    if (text.length > LiveDetailData.maxMessageLength) {
      setState(() {
        _errorText =
            'Pesan maksimal ${LiveDetailData.maxMessageLength} karakter.';
      });
      return;
    }

    final user = _auth.currentUser;
    if (user == null) {
      setState(() {
        _errorText = 'Silakan masuk terlebih dahulu untuk mengirim pesan.';
      });
      return;
    }

    setState(() {
      _isSending = true;
      _errorText = null;
    });

    try {
      final senderName = _resolvedDisplayName ??
          (user.displayName?.trim().isNotEmpty == true
              ? user.displayName!.trim()
              : (user.isAnonymous ? 'Tamu Shop Sphere' : 'Pembeli'));
      final isHostSeller =
          widget.item.shopId.isNotEmpty &&
          matrixSessionAuth.shopId == widget.item.shopId;

      final payload = LiveChatMessage(
        id: '',
        senderUid: user.uid,
        senderName: senderName,
        senderRole: isHostSeller ? 'seller' : 'buyer',
        senderPhotoUrl: _resolvedPhotoUrl ?? user.photoURL,
        isSeller: isHostSeller,
        text: text,
        createdAtMs: DateTime.now().millisecondsSinceEpoch,
      );

      await _db.ref(_messagesPath).push().set(payload.toRtdbMap());

      unawaited(
        _unifiedService
            .logEvent(
              appKey: MatrixAppSource.shopSphere.key,
              appLabel: MatrixAppSource.shopSphere.label,
              eventName: 'shop_live_chat_sent',
              params: <String, Object?>{
                'stream_id': widget.item.id,
                'shop_id': widget.item.shopId,
                'uid': user.uid,
              },
            )
            .catchError((_) {}),
      );

      if (overrideText == null) {
        _messageController.clear();
      }
      _scrollToBottom();
    } catch (e, st) {
      unawaited(
        _unifiedService
            .recordLog(
              app: MatrixAppSource.shopSphere,
              level: TelemetryLogLevel.error,
              message: 'Gagal mengirim pesan live (${widget.item.id}): $e',
              error: e,
              stackTrace: st,
            )
            .catchError((_) {}),
      );
      if (!mounted) return;
      setState(() {
        _errorText = 'Gagal mengirim pesan: $e';
      });
    } finally {
      if (mounted) {
        setState(() => _isSending = false);
      }
    }
  }

  void _handleOpenCart() {
    if (widget.onOpenCart != null) {
      widget.onOpenCart!();
      return;
    }
    AppNavigation.pushToCart(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          LiveDetailBody(
            item: widget.item,
            messages: _messages,
            isLoadingMessages: _isLoadingMessages,
            currentUid: _auth.currentUser?.uid,
            messageController: _messageController,
            scrollController: _scrollController,
            isSending: _isSending,
            errorText: _errorText,
            onSendMessage: () => unawaited(_sendMessage()),
            onSendQuickMessage: (quick) => unawaited(_sendMessage(quick)),
            onOpenCart: _handleOpenCart,
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: LiveDetailAppBar(
              item: widget.item,
              onBack: () => Navigator.of(context).pop(),
              onOpenCart: _handleOpenCart,
            ),
          ),
        ],
      ),
    );
  }
}
