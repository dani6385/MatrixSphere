import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';
import 'package:shared_core/shared_core.dart';

import 'widgets/live_streaming_appbar.dart';
import 'widgets/live_streaming_body.dart';
import 'widgets/live_streaming_data.dart';
import 'widgets/live_streaming_end_drawer.dart';
import 'widgets/live_streaming_main_drawer.dart';

class LiveStreamingScreen extends StatefulWidget {
  const LiveStreamingScreen({super.key});

  @override
  State<LiveStreamingScreen> createState() => _LiveStreamingScreenState();
}

class _LiveStreamingScreenState extends State<LiveStreamingScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final TextEditingController _searchController = TextEditingController();
  final SyncController _sync = SyncController();

  Timer? _liveTimer;
  int _elapsedSeconds = 0;

  LiveBroadcastState _broadcastState = LiveBroadcastState.idle;
  bool _micEnabled = true;
  bool _cameraEnabled = true;
  bool _isSearching = false;
  String _searchQuery = '';

  static const _streamKey = 'live_seller_ms_9042_prod';

  static const _company = CompanyDrawerProfile(
    name: 'Matrix Sphere',
    tagline: 'Seller Live Studio & Commerce Operations',
    bannerUrl:
        'https://images.unsplash.com/photo-1518770660439-4636190af475?w=1200',
    logoUrl: 'https://images.unsplash.com/photo-1558494949-ef010cbdcc31?w=400',
  );

  late SellerDrawerProfile _seller;
  late List<SellerStreamChannel> _channels;
  late SellerStreamChannel _activeChannel;
  late List<SellerChatMessage> _messages;

  @override
  void initState() {
    super.initState();
    _seller = const SellerDrawerProfile(
      name: 'Dani Nurjaman',
      shopName: 'Seller Sphere • Store Utama',
      email: 'dani@matrixsphere.local',
      bannerUrl:
          'https://images.unsplash.com/photo-1451187580459-43490279c0fa?w=1200',
      avatarUrl:
          'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?w=400',
      isLive: false,
      totalFollowers: 1240,
      totalSalesCount: 386,
    );

    _channels = const [
      SellerStreamChannel(
        id: 'ROOM-01',
        title: 'Flash Sale Perlengkapan & Paket Usaha',
        category: 'Live Commerce',
        ingestUrl: 'rtmp://live.matrixsphere.local/seller/room01',
        protocol: SellerStreamProtocol.rtmp,
        isOnline: false,
        viewerCount: 42,
        resolutionLabel: '1080p',
        bitrateLabel: '3.5 Mbps',
      ),
      SellerStreamChannel(
        id: 'ROOM-02',
        title: 'Demo Produk Kue & Hampers Batch Baru',
        category: 'Bakery & F&B',
        ingestUrl: 'rtmp://live.matrixsphere.local/seller/room02',
        protocol: SellerStreamProtocol.srt,
        isOnline: false,
        viewerCount: 19,
        resolutionLabel: '720p',
        bitrateLabel: '2.2 Mbps',
      ),
    ];
    _activeChannel = _channels.first;

    _messages = const [
      SellerChatMessage(
        id: 'M-1',
        sender: 'Rina',
        message: 'Kak, paket hematnya masih ready stok?',
        timeLabel: '02:31',
      ),
      SellerChatMessage(
        id: 'M-2',
        sender: 'Budi',
        message: 'Bisa kirim ke Cianjur hari ini?',
        timeLabel: '02:32',
      ),
    ];
  }

  @override
  void dispose() {
    _sync.dispose();
    _liveTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  String get _elapsedLabel {
    final minutes = (_elapsedSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (_elapsedSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  void _toggleSearch() {
    setState(() {
      if (_isSearching) {
        _searchController.clear();
        _searchQuery = '';
      }
      _isSearching = !_isSearching;
    });
  }

  Future<void> _toggleBroadcast() async {
    if (_broadcastState == LiveBroadcastState.live) {
      _liveTimer?.cancel();
      setState(() {
        _broadcastState = LiveBroadcastState.idle;
        _elapsedSeconds = 0;
        _activeChannel = _activeChannel.copyWith(isOnline: false);
        _channels = _channels
            .map((c) => c.id == _activeChannel.id ? _activeChannel : c)
            .toList();
        _seller = SellerDrawerProfile(
          name: _seller.name,
          shopName: _seller.shopName,
          email: _seller.email,
          bannerUrl: _seller.bannerUrl,
          avatarUrl: _seller.avatarUrl,
          isLive: false,
          totalFollowers: _seller.totalFollowers,
          totalSalesCount: _seller.totalSalesCount,
        );
      });
      return;
    }

    setState(() => _broadcastState = LiveBroadcastState.connecting);
    await Future<void>.delayed(const Duration(milliseconds: 700));
    if (!mounted) return;

    setState(() {
      _broadcastState = LiveBroadcastState.live;
      _elapsedSeconds = 0;
      _activeChannel = _activeChannel.copyWith(isOnline: true);
      _channels = _channels
          .map((c) => c.id == _activeChannel.id ? _activeChannel : c)
          .toList();
      _seller = SellerDrawerProfile(
        name: _seller.name,
        shopName: _seller.shopName,
        email: _seller.email,
        bannerUrl: _seller.bannerUrl,
        avatarUrl: _seller.avatarUrl,
        isLive: true,
        totalFollowers: _seller.totalFollowers,
        totalSalesCount: _seller.totalSalesCount,
      );
    });

    _liveTimer?.cancel();
    _liveTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _elapsedSeconds++);
    });
  }

  Future<void> _refreshStatus() async {
    return _sync.run(() async {
      // Ganti dengan cek RTMP/MediaMTX, RTDB, atau fetch data modul
      await Future<void>.delayed(const Duration(milliseconds: 500));
    });
  }

  void _sendSellerChat(String text) {
    final now = TimeOfDay.now();
    final timeLabel =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    setState(() {
      _messages = [
        ..._messages,
        SellerChatMessage(
          id: 'M-${DateTime.now().millisecondsSinceEpoch}',
          sender: _seller.name,
          message: text,
          timeLabel: timeLabel,
          isSeller: true,
        ),
      ];
    });
  }

  Future<void> _copyStreamKey() async {
    await Clipboard.setData(const ClipboardData(text: _streamKey));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Stream key disalin ke clipboard.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isLive = _broadcastState == LiveBroadcastState.live;

    return Scaffold(
      key: _scaffoldKey,
      appBar: LiveStreamingAppBar(
        isLive: isLive,
        isSearching: _isSearching,
        viewerCount: _activeChannel.viewerCount,
        elapsedLabel: _elapsedLabel,
        searchController: _searchController,
        onSearchChanged: (value) => setState(() => _searchQuery = value),
        onToggleSearch: _toggleSearch,
        onRefresh: _refreshStatus,
        onOpenEndDrawer: () => _scaffoldKey.currentState?.openEndDrawer(),
      ),
      drawer: LiveStreamingMainDrawer(
        company: _company,
        channels: _channels,
        activeChannelId: _activeChannel.id,
        onSelectChannel: (ch) => setState(() => _activeChannel = ch),
        onNavigateHome: () => AppNavigation.goToHome(context),
        onNavigateManagement: () => AppNavigation.pushToManagement(context),
        onNavigateAttendanceHistory: () => AppNavigation.pushToAttendanceHistory(context),
        onNavigateTransaction: () => AppNavigation.pushToTransaction(context),
        onNavigateFinancial: () => AppNavigation.pushToFinancial(context),
        onNavigateSimulation: () => AppNavigation.pushToSimulation(context),
        onNavigateSettings: () => AppNavigation.pushToSettings(context),
      ),
      endDrawer: LiveStreamingEndDrawer(
        seller: _seller,
        streamKeyMasked: 'live_seller_••••_9042',
        onCopyStreamKey: _copyStreamKey,
        onOpenProfile: () => AppNavigation.pushToUserProfile(context),
        onOpenCompanyProfile: () => AppNavigation.pushToCompanyProfile(context),
        onOpenSettings: () => AppNavigation.pushToSettings(context),
        onLogout: () {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Sesi keluar belum terhubung')),
          );
        },
      ),
      body: LiveStreamingBody(
        activeChannel: _activeChannel,
        channels: _channels,
        messages: _messages,
        broadcastState: _broadcastState,
        micEnabled: _micEnabled,
        cameraEnabled: _cameraEnabled,
        pinnedProduct: 'Paket Bundling Promo Live • Stok Tersedia',
        searchQuery: _searchQuery,
        onToggleBroadcast: _toggleBroadcast,
        onToggleMic: () => setState(() => _micEnabled = !_micEnabled),
        onToggleCamera: () => setState(() => _cameraEnabled = !_cameraEnabled),
        onFlipCamera: () {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Kamera depan/belakang ditukar.')),
          );
        },
        onSendChat: _sendSellerChat,
        onSelectChannel: (ch) => setState(() => _activeChannel = ch),
        onRefresh: _refreshStatus,
      ),
    );
  }
}
