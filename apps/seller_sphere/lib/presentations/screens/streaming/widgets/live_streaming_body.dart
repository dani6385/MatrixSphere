import 'package:flutter/material.dart';
import 'live_streaming_data.dart';

class LiveStreamingBody extends StatefulWidget {
  final SellerStreamChannel activeChannel;
  final List<SellerStreamChannel> channels;
  final List<SellerChatMessage> messages;
  final LiveBroadcastState broadcastState;
  final bool micEnabled;
  final bool cameraEnabled;
  final String pinnedProduct;
  final String searchQuery;
  final VoidCallback onToggleBroadcast;
  final VoidCallback onToggleMic;
  final VoidCallback onToggleCamera;
  final VoidCallback onFlipCamera;
  final ValueChanged<String> onSendChat;
  final ValueChanged<SellerStreamChannel> onSelectChannel;
  final Future<void> Function()? onRefresh;

  const LiveStreamingBody({
    super.key,
    required this.activeChannel,
    required this.channels,
    required this.messages,
    required this.broadcastState,
    required this.micEnabled,
    required this.cameraEnabled,
    required this.pinnedProduct,
    this.searchQuery = '',
    required this.onToggleBroadcast,
    required this.onToggleMic,
    required this.onToggleCamera,
    required this.onFlipCamera,
    required this.onSendChat,
    required this.onSelectChannel,
    this.onRefresh,
  });

  @override
  State<LiveStreamingBody> createState() => _LiveStreamingBodyState();
}

class _LiveStreamingBodyState extends State<LiveStreamingBody> {
  final TextEditingController _chatController = TextEditingController();

  @override
  void dispose() {
    _chatController.dispose();
    super.dispose();
  }

  void _submitChat() {
    final text = _chatController.text.trim();
    if (text.isEmpty) return;
    widget.onSendChat(text);
    _chatController.clear();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isLive = widget.broadcastState == LiveBroadcastState.live;
    final isConnecting =
        widget.broadcastState == LiveBroadcastState.connecting;

    final q = widget.searchQuery.trim().toLowerCase();
    final filteredChannels = q.isEmpty
        ? widget.channels
        : widget.channels
            .where(
              (c) =>
                  c.title.toLowerCase().contains(q) ||
                  c.category.toLowerCase().contains(q),
            )
            .toList();

    return RefreshIndicator(
      onRefresh: widget.onRefresh ?? () async {},
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          16,
          12,
          16,
          110 + MediaQuery.viewPaddingOf(context).bottom,
        ),
        children: [
          // Preview Studio Siaran Seller
          Card(
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              children: [
                AspectRatio(
                  aspectRatio: 16 / 9,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Container(
                        color: widget.cameraEnabled
                            ? const Color(0xFF121619)
                            : const Color(0xFF232629),
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                widget.cameraEnabled
                                    ? Icons.videocam
                                    : Icons.videocam_off,
                                color: Colors.white70,
                                size: 42,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                widget.cameraEnabled
                                    ? 'Preview: ${widget.activeChannel.title}'
                                    : 'Kamera Seller Dimatikan',
                                style: const TextStyle(color: Colors.white70),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Positioned(
                        top: 10,
                        left: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: isLive
                                ? const Color(0xFFDC2626)
                                : Colors.black.withValues(alpha: 0.65),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            isLive
                                ? 'LIVE • ${widget.activeChannel.viewerCount} penonton'
                                : (isConnecting ? 'MENGHUBUNGKAN...' : 'OFFLINE'),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        top: 10,
                        right: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.65),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '${widget.activeChannel.resolutionLabel ?? '1080p'} • ${widget.activeChannel.bitrateLabel ?? '3.5 Mbps'}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        left: 10,
                        right: 10,
                        bottom: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.72),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.push_pin,
                                color: Colors.amber,
                                size: 16,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  'Disematkan: ${widget.pinnedProduct}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Kontrol Studio Seller
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      IconButton.filledTonal(
                        onPressed: widget.onToggleMic,
                        icon: Icon(
                          widget.micEnabled ? Icons.mic : Icons.mic_off,
                        ),
                        tooltip: widget.micEnabled ? 'Mute mic' : 'Aktifkan mic',
                      ),
                      const SizedBox(width: 8),
                      IconButton.filledTonal(
                        onPressed: widget.onToggleCamera,
                        icon: Icon(
                          widget.cameraEnabled
                              ? Icons.videocam
                              : Icons.videocam_off,
                        ),
                        tooltip: widget.cameraEnabled
                            ? 'Matikan kamera'
                            : 'Aktifkan kamera',
                      ),
                      const SizedBox(width: 8),
                      IconButton.filledTonal(
                        onPressed: widget.onFlipCamera,
                        icon: const Icon(Icons.cameraswitch),
                        tooltip: 'Ganti kamera',
                      ),
                      const Spacer(),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor:
                              isLive ? scheme.error : const Color(0xFFDC2626),
                          foregroundColor: Colors.white,
                        ),
                        onPressed:
                            isConnecting ? null : widget.onToggleBroadcast,
                        icon: Icon(
                          isLive ? Icons.stop_circle : Icons.sensors,
                        ),
                        label: Text(
                          isLive
                              ? 'Akhiri Live'
                              : (isConnecting ? 'Menghubungkan' : 'Mulai Live'),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // Komentar / Chat Penonton Real-Time
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Interaksi Penonton',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 8),
                  for (final msg in widget.messages)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            msg.isSeller ? 'Seller: ' : '${msg.sender}: ',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 12.5,
                              color: msg.isSeller
                                  ? scheme.primary
                                  : scheme.onSurface,
                            ),
                          ),
                          Expanded(
                            child: Text(
                              msg.message,
                              style: const TextStyle(fontSize: 12.5),
                            ),
                          ),
                          Text(
                            msg.timeLabel,
                            style: TextStyle(
                              fontSize: 10.5,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _chatController,
                          textInputAction: TextInputAction.send,
                          onSubmitted: (_) => _submitChat(),
                          decoration: const InputDecoration(
                            hintText: 'Balas komentar / info promo...',
                            isDense: true,
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filled(
                        onPressed: _submitChat,
                        icon: const Icon(Icons.send),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 14),

          // Daftar Room Siaran Seller
          Text(
            'PILIH ROOM SIARAN',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                ),
          ),
          const SizedBox(height: 8),
          for (final ch in filteredChannels)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                selected: ch.id == widget.activeChannel.id,
                leading: Icon(
                  Icons.live_tv,
                  color: ch.isOnline ? const Color(0xFFEF4444) : scheme.outline,
                ),
                title: Text(
                  ch.title,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text('${ch.category} • ${ch.ingestUrl}'),
                trailing: Text('${ch.viewerCount} penonton'),
                onTap: () => widget.onSelectChannel(ch),
              ),
            ),
        ],
      ),
    );
  }
}
