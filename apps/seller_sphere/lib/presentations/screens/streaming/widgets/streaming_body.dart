import 'package:flutter/material.dart';
import 'streaming_data.dart';

class StreamingBody extends StatefulWidget {
  final List<StreamChannelItem> channels;
  final String searchQuery;
  final bool onlyOnline;
  final String? activeChannelId;
  final Future<void> Function()? onRefresh;
  final ValueChanged<StreamChannelItem>? onChannelTap;

  const StreamingBody({
    super.key,
    required this.channels,
    this.searchQuery = '',
    this.onlyOnline = false,
    this.activeChannelId,
    this.onRefresh,
    this.onChannelTap,
  });

  @override
  State<StreamingBody> createState() => _StreamingBodyState();
}

class _StreamingBodyState extends State<StreamingBody> {
  StreamProtocol? _selectedProtocol;

  List<StreamChannelItem> get _filteredChannels {
    final q = widget.searchQuery.trim().toLowerCase();
    return widget.channels.where((ch) {
      if (widget.onlyOnline && !ch.isOnline) return false;
      if (_selectedProtocol != null && ch.protocol != _selectedProtocol) {
        return false;
      }
      if (q.isEmpty) return true;
      return ch.name.toLowerCase().contains(q) ||
          ch.location.toLowerCase().contains(q) ||
          ch.sourceLabel.toLowerCase().contains(q);
    }).toList();
  }

  String _protocolLabel(StreamProtocol protocol) {
    switch (protocol) {
      case StreamProtocol.rtsp:
        return 'RTSP';
      case StreamProtocol.hls:
        return 'HLS';
      case StreamProtocol.webrtc:
        return 'WebRTC';
      case StreamProtocol.onvif:
        return 'ONVIF';
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final items = _filteredChannels;

    return RefreshIndicator(
      onRefresh: widget.onRefresh ?? () async {},
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          // Filter Protokol
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ChoiceChip(
                  label: Text('Semua (${widget.channels.length})'),
                  selected: _selectedProtocol == null,
                  onSelected: (_) => setState(() => _selectedProtocol = null),
                ),
                const SizedBox(width: 8),
                for (final proto in StreamProtocol.values) ...[
                  ChoiceChip(
                    label: Text(_protocolLabel(proto)),
                    selected: _selectedProtocol == proto,
                    onSelected: (_) => setState(
                      () => _selectedProtocol =
                          _selectedProtocol == proto ? null : proto,
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),

          const SizedBox(height: 12),

          if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 64),
              child: Column(
                children: [
                  Icon(
                    Icons.videocam_off_outlined,
                    size: 56,
                    color: scheme.onSurfaceVariant,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Tidak ada channel stream yang sesuai.',
                    style: TextStyle(color: scheme.onSurfaceVariant),
                  ),
                ],
              ),
            )
          else
            for (final ch in items) ...[
              _StreamCard(
                channel: ch,
                isActive: ch.id == widget.activeChannelId,
                protocolLabel: _protocolLabel(ch.protocol),
                onTap: () => widget.onChannelTap?.call(ch),
              ),
              const SizedBox(height: 12),
            ],
        ],
      ),
    );
  }
}

class _StreamCard extends StatelessWidget {
  final StreamChannelItem channel;
  final bool isActive;
  final String protocolLabel;
  final VoidCallback? onTap;

  const _StreamCard({
    required this.channel,
    required this.isActive,
    required this.protocolLabel,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final statusColor = channel.isOnline ? Colors.green : scheme.error;

    return Card(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isActive ? scheme.primary : scheme.outlineVariant,
          width: isActive ? 2 : 1,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 16 / 9,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (channel.thumbnailUrl != null &&
                      channel.thumbnailUrl!.isNotEmpty)
                    Image.network(
                      channel.thumbnailUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const _StreamPlaceholder(),
                    )
                  else
                    const _StreamPlaceholder(),
                  Positioned(
                    top: 10,
                    left: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.72),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: statusColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            channel.isOnline ? 'LIVE' : 'OFFLINE',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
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
                        color: Colors.black.withValues(alpha: 0.72),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        protocolLabel,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  if (channel.resolutionLabel != null ||
                      channel.latencyLabel != null)
                    Positioned(
                      bottom: 10,
                      right: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.65),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          [
                            if (channel.resolutionLabel != null)
                              channel.resolutionLabel!,
                            if (channel.latencyLabel != null)
                              channel.latencyLabel!,
                          ].join(' • '),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          channel.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15.5,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${channel.location} • ${channel.sourceLabel}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: scheme.onSurfaceVariant,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.play_circle_outline, size: 28),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StreamPlaceholder extends StatelessWidget {
  const _StreamPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF141816),
      child: const Center(
        child: Icon(
          Icons.videocam_outlined,
          color: Colors.white54,
          size: 40,
        ),
      ),
    );
  }
}
