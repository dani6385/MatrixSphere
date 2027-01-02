import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';
import 'package:matrix_sphere/navigations/app_routes.dart';
import 'package:shared_core/shared_core.dart';

class HomeQuickStatItem {
  final String label;
  final String value;
  final IconData icon;
  final VoidCallback? onTap;

  const HomeQuickStatItem({
    required this.label,
    required this.value,
    required this.icon,
    this.onTap,
  });
}

class HomeModuleCardItem {
  final String id;
  final String title;
  final String subtitle;
  final String category;
  final IconData icon;
  final Color color;
  final String? badgeCount;
  final VoidCallback onTap;

  const HomeModuleCardItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.category,
    required this.icon,
    required this.color,
    this.badgeCount,
    required this.onTap,
  });
}

class SellerHomeMetrics {
  final int pendingOrders;
  final int lowStockCount;
  final num todayRevenue;
  final int totalProducts;

  const SellerHomeMetrics({
    this.pendingOrders = 0,
    this.lowStockCount = 0,
    this.todayRevenue = 0,
    this.totalProducts = 0,
  });
}

class HomeData {
  HomeData._();

  static const String storeName = 'Seller Sphere Official';
  static const String storeTier = 'Verified Seller';
  static const String defaultCategory = 'Semua';

  static const List<String> categories = <String>[
    'Semua',
    'Operasional',
    'Ekosistem',
  ];

  static const Set<String> _pendingOrderStatuses = <String>{
    'pending',
    'preparing',
    'processing',
    'paid',
    'menunggu',
    'diproses',
  };

  static const Set<String> _excludedRevenueStatuses = <String>{
    'cancelled',
    'canceled',
    'rejected',
    'failed',
    'refunded',
    'batal',
  };

  /// Menghitung ringkasan performa toko langsung dari RTDB (`orders/$shopId`
  /// dan `products/$shopId`).
  static SellerHomeMetrics computeMetrics({
    Map<String, dynamic>? ordersMap,
    Map<String, dynamic>? productsMap,
    DateTime? now,
  }) {
    final reference = (now ?? DateTime.now()).toLocal();
    final ordersRoot = ordersMap ?? const <String, dynamic>{};
    final productsRoot = productsMap ?? const <String, dynamic>{};

    var pendingOrders = 0;
    num todayRevenue = 0;

    for (final raw in ordersRoot.values) {
      final order = SafeParse.asStringMap(raw);
      if (order.isEmpty) continue;
      final status = SafeParse.asString(order['status']).toLowerCase();

      if (_pendingOrderStatuses.contains(status)) {
        pendingOrders++;
      }

      if (!_excludedRevenueStatuses.contains(status)) {
        final createdAt = SafeParse.asDateTime(
          order['createdAt'] ?? order['updatedAt'],
        );
        final isToday =
            createdAt != null &&
            createdAt.year == reference.year &&
            createdAt.month == reference.month &&
            createdAt.day == reference.day;
        if (isToday) {
          todayRevenue += SafeParse.asNum(order['totalAmount']);
        }
      }
    }

    var lowStockCount = 0;
    var totalProducts = 0;
    for (final raw in productsRoot.values) {
      final product = SafeParse.asStringMap(raw);
      if (product.isEmpty) continue;
      totalProducts++;
      final stock = SafeParse.asInt(product['stock'], fallback: -1);
      if (stock >= 0 && stock <= 5) {
        lowStockCount++;
      }
    }

    return SellerHomeMetrics(
      pendingOrders: pendingOrders,
      lowStockCount: lowStockCount,
      todayRevenue: todayRevenue,
      totalProducts: totalProducts,
    );
  }

  static List<HomeQuickStatItem> buildQuickStats({
    SellerHomeMetrics? metrics,
    VoidCallback? onPendingOrdersTap,
    VoidCallback? onLowStockTap,
    VoidCallback? onRevenueTap,
  }) {
    final pendingText = metrics?.pendingOrders.toString() ?? '-';
    final lowStockText = metrics?.lowStockCount.toString() ?? '-';
    final revenueText = metrics != null
        ? CurrencyFormatter.formatCompact(
            metrics.todayRevenue,
            withSymbol: true,
          )
        : '-';

    return <HomeQuickStatItem>[
      HomeQuickStatItem(
        label: 'Perlu Dipacking',
        value: pendingText,
        icon: Icons.local_shipping_outlined,
        onTap: onPendingOrdersTap,
      ),
      HomeQuickStatItem(
        label: 'Stok Menipis',
        value: lowStockText,
        icon: Icons.warning_amber_rounded,
        onTap: onLowStockTap,
      ),
      HomeQuickStatItem(
        label: 'Omzet Hari Ini',
        value: revenueText,
        icon: Icons.payments_outlined,
        onTap: onRevenueTap,
      ),
    ];
  }

  static List<String> buildRecentActivities({SellerHomeMetrics? metrics}) {
    final String orderActivity;
    final String stockActivity;

    if (metrics == null) {
      orderActivity = 'Memeriksa pesanan terbaru di Transaksi...';
      stockActivity = 'Memeriksa ketersediaan stok produk...';
    } else {
      orderActivity = metrics.pendingOrders == 0
          ? 'Tidak ada pesanan yang menunggu dikirim'
          : '${metrics.pendingOrders} pesanan menunggu proses pengiriman';
      stockActivity = metrics.lowStockCount == 0
          ? 'Semua stok produk (${metrics.totalProducts} SKU) dalam kondisi aman'
          : '${metrics.lowStockCount} produk stok menipis perlu segera restok';
    }

    return <String>[
      orderActivity,
      stockActivity,
      'Ringkasan omzet & arus kas diperbarui pada modul Keuangan',
    ];
  }

  static List<HomeModuleCardItem> modules(
    BuildContext context, {
    SellerHomeMetrics? metrics,
    int unreadChats = 0,
    int unreadNotifications = 0,
  }) {
    final String? orderBadge =
        (metrics != null && metrics.pendingOrders > 0)
        ? metrics.pendingOrders.toString()
        : null;
    final String? chatBadge = unreadChats > 0 ? '$unreadChats' : null;
    final String? notifBadge = unreadNotifications > 0
        ? '$unreadNotifications'
        : null;

    return <HomeModuleCardItem>[
      HomeModuleCardItem(
        id: 'attendance',
        title: 'Absensi',
        subtitle: 'Check-in, check-out & rekap kehadiran staf',
        category: 'Operasional',
        icon: Icons.fingerprint,
        color: Colors.green,
        onTap: () => context.go(AppRoutes.attendance),
      ),
      HomeModuleCardItem(
        id: 'live',
        title: 'Live',
        subtitle: 'Siaran langsung & promosi produk toko',
        category: 'Operasional',
        icon: Icons.live_tv_rounded,
        color: Colors.blue,
        onTap: () => context.go(AppRoutes.liveStreaming),
      ),
      HomeModuleCardItem(
        id: 'transaction',
        title: 'Transaksi',
        subtitle: 'Pesanan masuk, kasir & status pengiriman',
        category: 'Operasional',
        icon: Icons.receipt_long_rounded,
        color: Colors.indigo,
        badgeCount: orderBadge,
        onTap: () => context.go(AppRoutes.transaction),
      ),
      HomeModuleCardItem(
        id: 'financial',
        title: 'Keuangan',
        subtitle: 'Omzet, saldo, riwayat & laporan kas',
        category: 'Ekosistem',
        icon: Icons.account_balance_wallet_outlined,
        color: Colors.deepOrange,
        onTap: () => context.go(AppRoutes.financial),
      ),
      HomeModuleCardItem(
        id: 'chats',
        title: 'Chats',
        subtitle: 'Komunikasi dengan pembeli & tim toko',
        category: 'Ekosistem',
        icon: Icons.chat_bubble_outline,
        color: Colors.teal,
        badgeCount: chatBadge,
        onTap: () => AppNavigation.pushTochating(context),
      ),
      HomeModuleCardItem(
        id: 'notifications',
        title: 'Notifications',
        subtitle: 'Notifikasi pesanan & pembaruan toko',
        category: 'Ekosistem',
        icon: Icons.notifications_none,
        color: Colors.purple,
        badgeCount: notifBadge,
        onTap: () => AppNavigation.pushToNotification(context),
      ),
    ];
  }

  static List<HomeModuleCardItem> filteredModules(
    BuildContext context,
    String selectedCategory, {
    SellerHomeMetrics? metrics,
    int unreadChats = 0,
    int unreadNotifications = 0,
  }) {
    final items = modules(
      context,
      metrics: metrics,
      unreadChats: unreadChats,
      unreadNotifications: unreadNotifications,
    );
    if (selectedCategory == defaultCategory) return items;
    return items.where((item) => item.category == selectedCategory).toList();
  }
}
