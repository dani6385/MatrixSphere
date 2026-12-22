import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'widgets/streaming_appbar.dart';
import 'widgets/streaming_body.dart';
import 'widgets/streaming_data.dart';
import 'widgets/streaming_end_drawer.dart';
import 'widgets/streaming_main_drawer.dart';

class StreamingScreen extends StatefulWidget {
  const StreamingScreen({super.key});

  @override
  State<StreamingScreen> createState() => _StreamingScreenState();
}

class _StreamingScreenState extends State<StreamingScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final TextEditingController _searchController = TextEditingController();

  bool _isSearching = false;
  bool _onlyOnline = false;
  bool _isSyncing = false;
  String _searchQuery = '';
  String? _activeChannelId;

  static const _company = CompanyDrawerProfile(
    name: 'Matrix Sphere',
    tagline: 'Operasional, Telemetri & Monitoring CCTV',
    bannerUrl:
        'https://images.unsplash.com/photo-1518770660439-4636190af475?w=1200',
    logoUrl:
        'https://images.unsplash.com/photo-1558494949-ef010cbdcc31?w=400',
  );

  static const _user = UserDrawerProfile(
    name: 'Dani Nurjaman',
    roleLabel: 'Teknisi Pengairan & Kelistrikan',
    email: 'dani@matrixsphere.local',
    bannerUrl:
        'https://images.unsplash.com/photo-1451187580459-43490279c0fa?w=1200',
    avatarUrl:
        'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?w=400',
    isOnline: true,
  );

  late List<StreamChannelItem> _channels;

  @override
  void initState() {
    super.initState();
    _channels = const [
      StreamChannelItem(
        id: 'CAM-01',
        name: 'Gerbang Utama & Parkir',
        location: 'Sekolah / Kampus',
        sourceLabel: 'MediaMTX • DH-IPC-HFW',
        streamUrl: 'rtsp://192.168.1.50:8554/cam01',
        protocol: StreamProtocol.rtsp,
        isOnline: true,
        latencyLabel: '180 ms',
        resolutionLabel: '1080p',
      ),
      StreamChannelItem(
        id: 'CAM-02',
        name: 'Rumah Pompa Booster 1.5 PK',
        location: 'Tangki 20.000L',
        sourceLabel: 'DVR-01 • Ch 02',
        streamUrl: 'rtsp://192.168.1.50:8554/pump_room',
        protocol: StreamProtocol.webrtc,
        isOnline: true,
        latencyLabel: '95 ms',
        resolutionLabel: '720p',
      ),
      StreamChannelItem(
        id: 'CAM-03',
        name: 'Koridor Gedung Barat',
        location: 'DVR-02 • SmartPSS',
        sourceLabel: 'EZVIZ IP',
        streamUrl: 'https://stream.matrixsphere.local/hls/cam03/index.m3u8',
        protocol: StreamProtocol.hls,
        isOnline: false,
        resolutionLabel: '1080p',
      ),
    ];
    _activeChannelId = _channels.first.id;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  int get _onlineCount => _channels.where((c) => c.isOnline).length;

  void _toggleSearch() {
    setState(() {
      if (_isSearching) {
        _searchController.clear();
        _searchQuery = '';
      }
      _isSearching = !_isSearching;
    });
  }

  Future<void> _refreshStreams() async {
    if (_isSyncing) return;
    setState(() => _isSyncing = true);
    try {
      // Ganti dengan health-check MediaMTX / API status kamera
      await Future<void>.delayed(const Duration(milliseconds: 550));
    } finally {
      if (mounted) {
        setState(() => _isSyncing = false);
      }
    }
  }

  void _openChannelSheet(StreamChannelItem channel) {
    setState(() => _activeChannelId = channel.id);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        final scheme = Theme.of(context).colorScheme;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  channel.name,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${channel.location} • ${channel.sourceLabel}',
                  style: TextStyle(color: scheme.onSurfaceVariant),
                ),
                const Divider(height: 20),
                SelectableText(
                  channel.streamUrl,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: channel.isOnline
                        ? () {
                            Navigator.pop(context);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Membuka player ${channel.name}...',
                                ),
                              ),
                            );
                          }
                        : null,
                    icon: const Icon(Icons.play_arrow),
                    label: Text(
                      channel.isOnline
                          ? 'Putar di Player'
                          : 'Channel Sedang Offline',
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      appBar: StreamingAppBar(
        onlineCount: _onlineCount,
        totalCount: _channels.length,
        isSearching: _isSearching,
        onlyOnline: _onlyOnline,
        isSyncing: _isSyncing,
        searchController: _searchController,
        onSearchChanged: (value) => setState(() => _searchQuery = value),
        onToggleSearch: _toggleSearch,
        onToggleOnlyOnline: () => setState(() => _onlyOnline = !_onlyOnline),
        onRefresh: _refreshStreams,
        onOpenEndDrawer: () => _scaffoldKey.currentState?.openEndDrawer(),
      ),
      drawer: StreamingMainDrawer(
        company: _company,
        channels: _channels,
        activeChannelId: _activeChannelId,
        onSelectChannel: _openChannelSheet,
        onNavigateHome: () => context.go('/'),
        onNavigateManagement: () => context.push('/management'),
        onNavigateAttendanceHistory: () => context.push('/attendance-history'),
        onNavigateAttendanceCalendar: () => context.push('/attendance-calendar'),
        onNavigateNotifications: () => context.push('/notifications'),
        onNavigateSettings: () => context.push('/settings'),
      ),
      endDrawer: StreamingEndDrawer(
        user: _user,
        onOpenProfile: () => context.push('/profile'),
        onOpenCompanyProfile: () => context.push('/company-profile'),
        onOpenSettings: () => context.push('/settings'),
        onLogout: () {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Sesi keluar belum terhubung')),
          );
        },
      ),
      body: StreamingBody(
        channels: _channels,
        searchQuery: _searchQuery,
        onlyOnline: _onlyOnline,
        activeChannelId: _activeChannelId,
        onRefresh: _refreshStreams,
        onChannelTap: _openChannelSheet,
      ),
    );
  }
}
