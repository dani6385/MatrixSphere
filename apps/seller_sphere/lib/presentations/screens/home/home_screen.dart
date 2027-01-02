import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';
import 'package:matrix_sphere/navigations/app_routes.dart';
import 'package:seller_sphere/navigations/seller_role_guard.dart';
import 'package:shared_core/shared_core.dart';
import 'package:shared_services/shared_services.dart';
import 'package:shared_ui/shared_ui.dart';

import 'data/home_data.dart';
import 'widgets/home_appbar.dart';
import 'widgets/home_body.dart';
import 'widgets/home_end_drawer.dart';
import 'widgets/home_main_drawer.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final String _selectedCategory = HomeData.defaultCategory;
  final bool _showMetricsSummary = true;

  StreamSubscription<User?>? _authSub;
  StreamSubscription<DatabaseEvent>? _chatsSub;
  StreamSubscription<DatabaseEvent>? _notificationsSub;
  String? _subscribedUid;
  String? _loadedShopId;
  int _unreadChats = 0;
  int _unreadNotifications = 0;
  SellerHomeMetrics? _metrics;

  String? _lastPromptedNoShopUid;
  bool _isForcingLogout = false;

  @override
  void initState() {
    super.initState();
    SellerRoleGuard.instance.addListener(_onGuardChanged);
    _bindBadgeStreams(FirebaseAuth.instance.currentUser?.uid);
    _authSub = FirebaseAuth.instance.authStateChanges().listen((user) {
      _bindBadgeStreams(user?.uid);
    });
    unawaited(_loadMetrics());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkMissingShopIdPrompt();
    });
  }

  @override
  void dispose() {
    SellerRoleGuard.instance.removeListener(_onGuardChanged);
    unawaited(_authSub?.cancel());
    unawaited(_chatsSub?.cancel());
    unawaited(_notificationsSub?.cancel());
    super.dispose();
  }

  void _onGuardChanged() {
    _checkMissingShopIdPrompt();
    final currentShopId = SellerRoleGuard.instance.session.shopId?.trim() ?? '';
    if (currentShopId.isNotEmpty && currentShopId != _loadedShopId) {
      unawaited(_loadMetrics());
    }
  }

  void _bindBadgeStreams(String? rawUid) {
    final uid = rawUid?.trim() ?? '';
    if (_subscribedUid == uid) return;
    _subscribedUid = uid;

    unawaited(_chatsSub?.cancel());
    unawaited(_notificationsSub?.cancel());
    _chatsSub = null;
    _notificationsSub = null;

    if (uid.isEmpty) {
      if (mounted) {
        setState(() {
          _unreadChats = 0;
          _unreadNotifications = 0;
        });
      } else {
        _unreadChats = 0;
        _unreadNotifications = 0;
      }
      return;
    }

    final db = FirebaseDatabase.instance;

    _chatsSub = db.ref('chats/user_chats/$uid').onValue.listen(
      (event) {
        final raw = event.snapshot.value;
        var unread = 0;
        if (raw is Map) {
          for (final value in raw.values) {
            if (value is Map && SafeParse.asInt(value['unreadCount']) > 0) {
              unread++;
            }
          }
        }
        if (!mounted || _subscribedUid != uid || _unreadChats == unread) {
          return;
        }
        setState(() => _unreadChats = unread);
      },
      onError: (_) {
        if (!mounted || _subscribedUid != uid) return;
        setState(() => _unreadChats = 0);
      },
    );

    _notificationsSub = db.ref('notifications/$uid').onValue.listen(
      (event) {
        final raw = event.snapshot.value;
        var unread = 0;
        if (raw is Map) {
          for (final value in raw.values) {
            if (value is! Map) continue;
            final rawIsRead = value['isRead'];
            final rawIsUnread = value['isUnread'];
            final readAtMs = SafeParse.asTimestampMs(value['readAt']);
            final bool isRead = rawIsRead is bool
                ? rawIsRead
                : (rawIsUnread is bool ? !rawIsUnread : readAtMs != null);
            if (!isRead) unread++;
          }
        }
        if (!mounted ||
            _subscribedUid != uid ||
            _unreadNotifications == unread) {
          return;
        }
        setState(() => _unreadNotifications = unread);
      },
      onError: (_) {
        if (!mounted || _subscribedUid != uid) return;
        setState(() => _unreadNotifications = 0);
      },
    );
  }

  Future<void> _loadMetrics() async {
    final shopId = SellerRoleGuard.instance.session.shopId?.trim() ?? '';
    if (shopId.isEmpty) {
      if (mounted) setState(() => _metrics = const SellerHomeMetrics());
      return;
    }
    _loadedShopId = shopId;

    try {
      final results = await Future.wait<Map<String, dynamic>?>([
        rtdbService.getMap('orders/$shopId').catchError((_) => null),
        rtdbService.getMap('products/$shopId').catchError((_) => null),
      ]);
      final computed = HomeData.computeMetrics(
        ordersMap: results[0],
        productsMap: results[1],
      );
      if (!mounted || _loadedShopId != shopId) return;
      setState(() => _metrics = computed);
    } catch (_) {
      // Biarkan nilai sebelumnya jika pembacaan RTDB gagal.
    }
  }

  Future<void> _handlePullToRefresh() async {
    await _loadMetrics();
    if (!mounted) return;
    showCenterSnackBar(context, 'Ringkasan Home diperbarui');
  }

  void _checkMissingShopIdPrompt() {
    if (!mounted || _isForcingLogout) return;
    final guard = SellerRoleGuard.instance;
    final session = guard.session;

    if (!session.isAuthenticated || guard.isSyncing || session.hasValidShopId) {
      if (!session.isAuthenticated || session.hasValidShopId) {
        _lastPromptedNoShopUid = null;
      }
      return;
    }

    final uid = session.uid?.trim() ?? '';
    if (uid.isEmpty || _lastPromptedNoShopUid == uid) return;
    _lastPromptedNoShopUid = uid;
    _isForcingLogout = true;

    unawaited(_forceLogoutNoShop());
  }

  Future<void> _forceLogoutNoShop() async {
    final messenger = mounted ? ScaffoldMessenger.maybeOf(context) : null;
    final router = mounted ? GoRouter.of(context) : null;

    try {
      await FirebaseAuth.instance.signOut();
    } catch (_) {}
    matrixSessionAuth.signOutSession();
    SellerRoleGuard.instance.clearSession();

    if (mounted) {
      setState(() => _isForcingLogout = false);
    } else {
      _isForcingLogout = false;
    }

    messenger
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Text('Anda belum memiliki toko.'),
          duration: const Duration(seconds: 6),
          action: SnackBarAction(
            label: 'Daftar Toko',
            onPressed: () => router?.push(AppRoutes.shopRegistration),
          ),
        ),
      );
    router?.go(AppRoutes.loginOption);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: HomeAppBar(
        unreadChats: _unreadChats,
        unreadNotifications: _unreadNotifications,
        onOpenChats: () => AppNavigation.pushTochating(context),
        onOpenNotifications: () => AppNavigation.pushToNotification(context),
      ),
      drawerEnableOpenDragGesture: false,
      drawer: const HomeMainDrawer(currentUid: null),
      endDrawerEnableOpenDragGesture: false,
      endDrawer: HomeEndDrawer(
        onOpenUserProfile: () => AppNavigation.pushToUserProfile(context),
      ),
      body: HomeBody(
        showMetricsSummary: _showMetricsSummary,
        selectedCategory: _selectedCategory,
        metrics: _metrics,
        unreadChats: _unreadChats,
        unreadNotifications: _unreadNotifications,
        onRefresh: _handlePullToRefresh,
        onPendingOrdersTap: () => context.go(AppRoutes.transaction),
        onLowStockTap: () => AppNavigation.pushToProduct(context),
        onRevenueTap: () => context.go(AppRoutes.financial),
      ),
    );
  }
}
