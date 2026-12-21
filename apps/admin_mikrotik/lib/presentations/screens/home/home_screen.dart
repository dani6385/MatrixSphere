// D:/matrixsphere/apps/admin_mikrotik/lib/screens/home/home_screen.dart
import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:admin_mikrotik/navigations/admin_role_guard.dart';

import 'widgets/home_appbar.dart';
import 'widgets/home_body.dart';
import 'widgets/home_end_drawer.dart';
import 'widgets/home_main_drawer.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    this.requestedShopId,
    this.sellerEmployeeId,
    this.requestedSalesAccountId,
    this.initialGuardResult,
  });

  final String? requestedShopId;
  final String? sellerEmployeeId;
  final String? requestedSalesAccountId;
  final AdminGuardDecisionResult? initialGuardResult;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final AdminRoleGuard _roleGuard = AdminRoleGuard();

  AdminGuardDecisionResult _guardResult = const AdminGuardDecisionResult(
    isAllowed: false,
    rejectMessage: 'Memverifikasi akses...',
  );

  bool _isLoadingGuard = true;
  bool _isRefreshing = false;
  bool _autoRefresh = true;
  bool _isRouterOnline = true;

  String _routerIdentity = 'RB4011-Mikrotik-Core';
  String _uptimeLabel = '14j 08m';
  double _cpuLoadPercent = 18.4;

  int _activeUsersCount = 0;
  int _hotspotCount = 0;
  int _pppoeCount = 0;

  String _protocolFilter = 'ALL'; // 'ALL', 'Hotspot', 'PPPoE'
  int _expiryWindowMinutes = 30; // 15, 30, 60
  String _currentRoute = '/home';

  List<MikrotikSessionItem> _sessions = const [];
  Timer? _autoRefreshTimer;

  @override
  void initState() {
    super.initState();
    if (widget.initialGuardResult != null) {
      _guardResult = widget.initialGuardResult!;
      _isLoadingGuard = false;
    }
    _initialize();
  }

  @override
  void dispose() {
    _autoRefreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _initialize() async {
    await _evaluateGuard();
    if (_guardResult.isAllowed) {
      await _syncTelemetry();
      _configureAutoRefresh();
    }
  }

  Future<void> _evaluateGuard() async {
    setState(() => _isLoadingGuard = true);
    final result = await _roleGuard.evaluateAdminAccess(
      requestedShopId: widget.requestedShopId,
      sellerEmployeeId: widget.sellerEmployeeId,
      requestedSalesAccountId: widget.requestedSalesAccountId,
      requireVoucherUploadPermission: true,
      signOutOnReject: false,
    );
    if (!mounted) return;
    setState(() {
      _guardResult = result;
      _isLoadingGuard = false;
    });
  }

  void _configureAutoRefresh() {
    _autoRefreshTimer?.cancel();
    if (!_autoRefresh) return;
    _autoRefreshTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      if (mounted && _guardResult.isAllowed && !_isRefreshing) {
        _syncTelemetry();
      }
    });
  }

  Future<void> _syncTelemetry() async {
    setState(() => _isRefreshing = true);
    try {
      // lakukan dengan Ganti dengan panggilan service RTDB / RouterOS API sebenarnya
      await Future<void>.delayed(const Duration(milliseconds: 350));
      if (!mounted) return;

      const sampleSessions = <MikrotikSessionItem>[
        MikrotikSessionItem(
          username: 'vcr-8821',
          ipAddress: '10.10.20.42',
          macAddress: 'A4:5E:60:19:2B:01',
          profile: 'paket-1hari',
          remaining: Duration(minutes: 12, seconds: 30),
          protocol: 'Hotspot',
        ),
        MikrotikSessionItem(
          username: 'pppoe-rtr-09',
          ipAddress: '172.16.8.19',
          macAddress: 'D8:07:B6:44:10:9C',
          profile: 'home-20mbps',
          remaining: Duration(minutes: 27, seconds: 10),
          protocol: 'PPPoE',
        ),
        MikrotikSessionItem(
          username: 'vcr-9014',
          ipAddress: '10.10.20.88',
          macAddress: '3C:22:FB:71:88:4E',
          profile: 'paket-3jam',
          remaining: Duration(minutes: 54),
          protocol: 'Hotspot',
        ),
      ];

      setState(() {
        _isRouterOnline = true;
        _routerIdentity = 'Mikrotik-${_guardResult.shopId ?? 'CORE'}';
        _hotspotCount = 46;
        _pppoeCount = 19;
        _activeUsersCount = _hotspotCount + _pppoeCount;
        _cpuLoadPercent = 21.6;
        _uptimeLabel = '14j 08m';
        _sessions = sampleSessions;
      });
    } finally {
      if (mounted) {
        setState(() => _isRefreshing = false);
      }
    }
  }

  List<MikrotikSessionItem> get _filteredExpiringSessions {
    final maxDuration = Duration(minutes: _expiryWindowMinutes);
    return _sessions.where((item) {
      final matchesProtocol =
          _protocolFilter == 'ALL' || item.protocol == _protocolFilter;
      return matchesProtocol && item.remaining <= maxDuration;
    }).toList();
  }

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _handleUploadVoucherSales() async {
    if (!_guardResult.canUploadVoucherSales) {
      _showSnack(
        'Upload ditolak: akun penjualan belum aktif atau tidak memiliki izin.',
      );
      return;
    }
    // lakukan dengan Navigasi ke halaman/form upload penjualan voucher dengan
    // shopId: _guardResult.shopId dan salesAccountId: _guardResult.salesAccountId
    _showSnack(
      'Siap upload voucher (Shop: ${_guardResult.shopId}, Sales: ${_guardResult.salesAccountId}).',
    );
  }

  Future<void> _handleRebootRouter() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Konfirmasi Reboot Router'),
        content: Text(
          'Reboot $_routerIdentity akan memutuskan sementara $_activeUsersCount sesi aktif. Lanjutkan?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Reboot'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      _showSnack('Perintah reboot dikirim ke $_routerIdentity.');
    }
  }

  void _handleFlushDns() {
    _showSnack('Cache DNS $_routerIdentity berhasil dibersihkan.');
  }

  void _handleExtendSession(MikrotikSessionItem item) {
    _showSnack('Sesi ${item.username} diperpanjang.');
  }

  void _handleDisconnectSession(MikrotikSessionItem item) {
    setState(() {
      _sessions = _sessions.where((s) => s.username != item.username).toList();
    });
    _showSnack('Sesi ${item.username} diputuskan.');
  }

  void _handleDisconnectAllExpired() {
    final expiredUsernames =
        _filteredExpiringSessions.map((s) => s.username).toSet();
    setState(() {
      _sessions =
          _sessions.where((s) => !expiredUsernames.contains(s.username)).toList();
    });
    _showSnack('${expiredUsernames.length} sesi yang akan berakhir diputuskan.');
  }

  void _handleNavigate(String route) {
    setState(() => _currentRoute = route);
    if (route == '/voucher-upload') {
      _handleUploadVoucherSales();
      return;
    }
    // lakukan dengan Integrasikan dengan GoRouter / Navigator sesuai rute aplikasi
    _showSnack('Navigasi ke $route');
  }

  Future<void> _handleLogout() async {
    _autoRefreshTimer?.cancel();
    await FirebaseAuth.instance.signOut();
    if (!mounted) return;
    _showSnack('Sesi keluar.');
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingGuard) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (!_guardResult.isAllowed) {
      return Scaffold(
        appBar: AppBar(title: const Text('Akses Ditolak')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.lock_outline_rounded, size: 52, color: Colors.redAccent),
                const SizedBox(height: 12),
                Text(
                  _guardResult.rejectMessage ??
                      'Akun tidak memenuhi syarat AdminRoleGuard.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: _initialize,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Cek Ulang Akses'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      key: _scaffoldKey,
      appBar: HomeAppBar(
        guardResult: _guardResult,
        routerIdentity: _routerIdentity,
        isRouterOnline: _isRouterOnline,
        isRefreshing: _isRefreshing,
        onRefresh: _syncTelemetry,
        onOpenMainDrawer: () => _scaffoldKey.currentState?.openDrawer(),
        onOpenEndDrawer: () => _scaffoldKey.currentState?.openEndDrawer(),
      ),
      drawer: HomeMainDrawer(
        guardResult: _guardResult,
        userEmail: user?.email ?? '',
        userUid: user?.uid ?? '',
        currentRoute: _currentRoute,
        onNavigate: _handleNavigate,
        onLogout: _handleLogout,
      ),
      endDrawer: HomeEndDrawer(
        protocolFilter: _protocolFilter,
        expiryWindowMinutes: _expiryWindowMinutes,
        autoRefresh: _autoRefresh,
        onProtocolFilterChanged: (protocol) {
          setState(() => _protocolFilter = protocol);
        },
        onExpiryWindowChanged: (minutes) {
          setState(() => _expiryWindowMinutes = minutes);
        },
        onAutoRefreshChanged: (value) {
          setState(() => _autoRefresh = value);
          _configureAutoRefresh();
        },
        onDisconnectAllExpired: _handleDisconnectAllExpired,
      ),
      body: HomeBody(
        guardResult: _guardResult,
        activeUsersCount: _activeUsersCount,
        hotspotCount: _hotspotCount,
        pppoeCount: _pppoeCount,
        cpuLoadPercent: _cpuLoadPercent,
        uptimeLabel: _uptimeLabel,
        expiringSessions: _filteredExpiringSessions,
        onUploadVoucherSales: _handleUploadVoucherSales,
        onRebootRouter: _handleRebootRouter,
        onFlushDns: _handleFlushDns,
        onSyncSessions: _syncTelemetry,
        onExtendSession: _handleExtendSession,
        onDisconnectSession: _handleDisconnectSession,
      ),
    );
  }
}
