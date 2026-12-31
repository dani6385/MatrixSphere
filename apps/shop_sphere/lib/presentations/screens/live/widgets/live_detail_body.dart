import 'package:flutter/material.dart';

import '../data/live_data.dart';
import '../data/live_detail_data.dart';

class LiveDetailBody extends StatelessWidget {
  const LiveDetailBody({
    super.key,
    required this.item,
    required this.messages,
    required this.isLoadingMessages,
    required this.currentUid,
    required this.messageController,
    required this.scrollController,
    required this.isSending,
    this.errorText,
    required this.onSendMessage,
    required this.onSendQuickMessage,
    required this.onOpenCart,
  });

  final SellerLiveStreamItem item;
  final List<LiveChatMessage> messages;
  final bool isLoadingMessages;
  final String? currentUid;
  final TextEditingController messageController;
  final ScrollController scrollController;
  final bool isSending;
  final String? errorText;
  final VoidCallback onSendMessage;
  final ValueChanged<String> onSendQuickMessage;
  final VoidCallback onOpenCart;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Stack(
      fit: StackFit.expand,
      children: [
        // Background stage / thumbnail siaran
        if (item.thumbnailUrl != null)
          Image.network(
            item.thumbnailUrl!,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => _stageFallback(colorScheme),
          )
        else
          _stageFallback(colorScheme),

        // Gradient scrim atas & bawah agar teks chat tetap jelas terbaca
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: const [0.0, 0.25, 0.55, 1.0],
              colors: [
                Colors.black.withValues(alpha: 0.58),
                Colors.black.withValues(alpha: 0.14),
                Colors.black.withValues(alpha: 0.42),
                Colors.black.withValues(alpha: 0.88),
              ],
            ),
          ),
        ),

        // Info status stage di bagian tengah-atas
        Positioned(
          top: 96,
          left: 20,
          right: 20,
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.36),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.16),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      item.isLive
                          ? Icons.sensors_rounded
                          : Icons.schedule_rounded,
                      color: item.isLive ? Colors.redAccent : Colors.white70,
                      size: 16,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        item.isLive
                            ? '${item.category} • Percakapan real-time aktif'
                            : 'Siaran belum dimulai • Anda tetap bisa kirim pesan',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (item.streamUrl != null) ...[
                const SizedBox(height: 6),
                Text(
                  item.streamUrl!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.65),
                    fontSize: 11,
                  ),
                ),
              ],
            ],
          ),
        ),

        // Panel percakapan live & composer pesan di bagian bawah
        AnimatedPadding(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOut,
          padding: EdgeInsets.only(bottom: bottomInset),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Daftar pesan real-time
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.sizeOf(context).height * 0.38,
                    minHeight: 140,
                  ),
                  child: _buildMessageList(context, colorScheme),
                ),

                if (errorText != null && errorText!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                    child: Text(
                      errorText!,
                      style: TextStyle(
                        color: Colors.red.shade200,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),

                // Quick message chips
                SizedBox(
                  height: 40,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 4,
                    ),
                    itemCount: LiveDetailData.quickMessages.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (_, index) {
                      final quick = LiveDetailData.quickMessages[index];
                      return ActionChip(
                        visualDensity: VisualDensity.compact,
                        backgroundColor: Colors.black.withValues(alpha: 0.45),
                        side: BorderSide(
                          color: Colors.white.withValues(alpha: 0.24),
                        ),
                        label: Text(
                          quick,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                          ),
                        ),
                        onPressed:
                            isSending ? null : () => onSendQuickMessage(quick),
                      );
                    },
                  ),
                ),

                // Composer input pesan
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
                  child: Row(
                    children: [
                      IconButton.filledTonal(
                        tooltip: 'Keranjang',
                        onPressed: onOpenCart,
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.orange.shade700,
                          foregroundColor: Colors.white,
                        ),
                        icon: const Icon(Icons.shopping_bag_rounded, size: 20),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: messageController,
                          enabled: !isSending,
                          maxLength: LiveDetailData.maxMessageLength,
                          textInputAction: TextInputAction.send,
                          onSubmitted: (_) => onSendMessage(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                          ),
                          decoration: InputDecoration(
                            counterText: '',
                            hintText: 'Tulis pesan ke siaran...',
                            hintStyle: TextStyle(
                              color: Colors.white.withValues(alpha: 0.65),
                              fontSize: 13,
                            ),
                            filled: true,
                            fillColor: Colors.white.withValues(alpha: 0.14),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 11,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(999),
                              borderSide: BorderSide(
                                color: Colors.white.withValues(alpha: 0.22),
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(999),
                              borderSide: BorderSide(
                                color: Colors.white.withValues(alpha: 0.22),
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(999),
                              borderSide: BorderSide(
                                color: colorScheme.primaryContainer,
                                width: 1.5,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filled(
                        tooltip: 'Kirim pesan',
                        onPressed: isSending ? null : onSendMessage,
                        icon: isSending
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.send_rounded, size: 20),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMessageList(BuildContext context, ColorScheme colorScheme) {
    if (isLoadingMessages && messages.isEmpty) {
      return const Center(
        child: SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
        ),
      );
    }

    if (messages.isEmpty) {
      return Align(
        alignment: Alignment.bottomLeft,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Text(
              'Belum ada percakapan. Sapa penjual atau tanyakan produk di sini!',
              style: TextStyle(color: Colors.white70, fontSize: 12.5),
            ),
          ),
        ),
      );
    }

    return ShaderMask(
      shaderCallback: (bounds) => const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        stops: [0.0, 0.16, 1.0],
        colors: [Colors.transparent, Colors.white, Colors.white],
      ).createShader(bounds),
      blendMode: BlendMode.dstIn,
      child: ListView.builder(
        controller: scrollController,
        padding: const EdgeInsets.fromLTRB(12, 16, 48, 8),
        itemCount: messages.length,
        itemBuilder: (context, index) {
          final msg = messages[index];
          final isMe = currentUid != null && msg.senderUid == currentUid;
          return _LiveChatBubble(
            message: msg,
            isMe: isMe,
            accentColor: colorScheme.primaryContainer,
          );
        },
      ),
    );
  }

  Widget _stageFallback(ColorScheme colorScheme) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.grey.shade900,
            colorScheme.primary.withValues(alpha: 0.72),
            Colors.black,
          ],
        ),
      ),
      child: Center(
        child: Icon(
          Icons.live_tv_rounded,
          size: 88,
          color: Colors.white.withValues(alpha: 0.18),
        ),
      ),
    );
  }
}

class _LiveChatBubble extends StatelessWidget {
  const _LiveChatBubble({
    required this.message,
    required this.isMe,
    required this.accentColor,
  });

  final LiveChatMessage message;
  final bool isMe;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    final bgColor = message.isSeller
        ? Colors.amber.shade900.withValues(alpha: 0.78)
        : isMe
        ? Colors.blueGrey.shade700.withValues(alpha: 0.76)
        : Colors.black.withValues(alpha: 0.46);

    final timeLabel = LiveDetailData.formatTime(message.createdAtMs);

    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(14),
          border: message.isSeller
              ? Border.all(color: Colors.amber.shade300.withValues(alpha: 0.65))
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Flexible(
              child: RichText(
                text: TextSpan(
                  style: const TextStyle(fontSize: 13, height: 1.3),
                  children: [
                    if (message.isSeller) ...[
                      WidgetSpan(
                        alignment: PlaceholderAlignment.middle,
                        child: Container(
                          margin: const EdgeInsets.only(right: 5),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.amber.shade400,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            'HOST',
                            style: TextStyle(
                              color: Colors.black87,
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ],
                    TextSpan(
                      text: '${isMe ? 'Anda' : message.senderName}: ',
                      style: TextStyle(
                        color: message.isSeller
                            ? Colors.amber.shade200
                            : accentColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    TextSpan(
                      text: message.text,
                      style: const TextStyle(color: Colors.white),
                    ),
                  ],
                ),
              ),
            ),
            if (timeLabel.isNotEmpty) ...[
              const SizedBox(width: 6),
              Text(
                timeLabel,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.58),
                  fontSize: 9.5,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
