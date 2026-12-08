import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:shared_services/shared_services.dart';

class ShopOrderItem {
  final String id;
  final String shopId;
  final String buyerId;
  final String status;
  final int totalAmount;
  final int itemCount;
  final int createdAt;

  const ShopOrderItem({
    required this.id,
    required this.shopId,
    required this.buyerId,
    required this.status,
    required this.totalAmount,
    required this.itemCount,
    required this.createdAt,
  });

  DateTime get createdDate => createdAt > 0
      ? DateTime.fromMillisecondsSinceEpoch(createdAt)
      : DateTime.now();

  factory ShopOrderItem.fromMap(String id, Map<dynamic, dynamic> map) {
    final rawTotal = map['totalAmount'];
    final rawCount = map['itemCount'];
    final rawCreated = map['createdAt'];

    return ShopOrderItem(
      id: id,
      shopId: (map['shopId'] ?? '').toString(),
      buyerId: (map['buyerId'] ?? '').toString(),
      status: (map['status'] ?? 'pending').toString().toLowerCase(),
      totalAmount: rawTotal is int
          ? rawTotal
          : rawTotal is num
              ? rawTotal.toInt()
              : 0,
      itemCount: rawCount is int
          ? rawCount
          : rawCount is num
              ? rawCount.toInt()
              : 0,
      createdAt: rawCreated is int
          ? rawCreated
          : rawCreated is num
              ? rawCreated.toInt()
              : 0,
    );
  }
}

class ShopOrderScreen extends StatefulWidget {
  final String userId;

  const ShopOrderScreen({
    super.key,
    required this.userId,
  });

  @override
  State<ShopOrderScreen> createState() => _ShopOrderScreenState();
}

class _ShopOrderScreenState extends State<ShopOrderScreen> {
  static const String _appKey = 'shop_sphere';
  static const String _appTitle = 'Shop Sphere';
  static const String _packageName = 'com.Shop.sphere';

  String _selectedStatus = 'all';
  late final String _effectiveUserId;
  late final Stream<List<ShopOrderItem>> _ordersStream;

  @override
  void initState() {
    super.initState();
    final authUid = FirebaseAuth.instance.currentUser?.uid ?? '';
    _effectiveUserId =
        widget.userId.trim().isNotEmpty ? widget.userId.trim() : authUid;

    crashlyticsService.setCustomKey('app_name', _appKey);
    crashlyticsService.setCustomKey('screen', 'ShopOrderScreen');
    _ordersStream = _watchOrdersForUser(_effectiveUserId);
  }

  Stream<List<ShopOrderItem>> _watchOrdersForUser(String buyerId) {
    if (buyerId.isEmpty) {
      return Stream.value(const <ShopOrderItem>[]);
    }

    final ref = FirebaseDatabase.instance
        .ref('orders')
        .orderByChild('buyerId')
        .equalTo(buyerId);

    return ref.onValue.map((event) {
      final raw = event.snapshot.value;
      if (raw is! Map) return <ShopOrderItem>[];

      final list = <ShopOrderItem>[];
      raw.forEach((key, value) {
        if (value is Map) {
          list.add(ShopOrderItem.fromMap(key.toString(), value));
        }
      });

      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    }).handleError((Object error, StackTrace stack) {
      final isPermissionDenied =
          error.toString().toLowerCase().contains('permission-denied');
      reportAppError(
        crashlytics: crashlyticsService,
        rtdb: crashReportRtdbService,
        appKey: _appKey,
        appTitle: _appTitle,
        packageName: _packageName,
        error: error,
        stackTrace: stack,
        reason: isPermissionDenied
            ? 'rtdb_permission_denied_watch_shop_orders'
            : 'rtdb_watch_shop_orders_failed',
        information: [
          'screen: ShopOrderScreen',
          'path: orders',
          'buyerId: $buyerId',
        ],
      );
    });
  }

  String _formatCurrency(int amount) {
    final str = amount.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) buffer.write('.');
      buffer.write(str[i]);
    }
    return 'Rp $buffer';
  }

  String _formatDate(DateTime dt) {
    final day = dt.day.toString().padLeft(2, '0');
    final month = dt.month.toString().padLeft(2, '0');
    final hour = dt.hour.toString().padLeft(2, '0');
    final minute = dt.minute.toString().padLeft(2, '0');
    return '$day/$month/${dt.year} • $hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    const filters = [
      ('all', 'Semua'),
      ('pending', 'Pending'),
      ('completed', 'Selesai'),
      ('cancelled', 'Dibatalkan'),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pesanan Saya • Shop Sphere'),
      ),
      body: Column(
        children: [
          SizedBox(
            height: 52,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              scrollDirection: Axis.horizontal,
              itemCount: filters.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final (key, label) = filters[index];
                final selected = _selectedStatus == key;
                return ChoiceChip(
                  label: Text(label),
                  selected: selected,
                  onSelected: (_) {
                    setState(() => _selectedStatus = key);
                  },
                );
              },
            ),
          ),
          Expanded(
            child: StreamBuilder<List<ShopOrderItem>>(
              stream: _ordersStream,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        'Gagal memuat pesanan: ${snapshot.error}',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }

                if (snapshot.connectionState == ConnectionState.waiting &&
                    !snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final allOrders = snapshot.data ?? const <ShopOrderItem>[];
                final filteredOrders = _selectedStatus == 'all'
                    ? allOrders
                    : allOrders
                        .where((o) => o.status == _selectedStatus)
                        .toList();

                if (filteredOrders.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        _effectiveUserId.isEmpty
                            ? 'Silakan login terlebih dahulu untuk melihat riwayat pesanan.'
                            : 'Belum ada pesanan pada kategori ini.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: filteredOrders.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final order = filteredOrders[index];
                    return Card(
                      child: ListTile(
                        leading: const Icon(Icons.receipt_long_outlined),
                        title: Text(
                          'Order #${order.id.length > 8 ? order.id.substring(0, 8) : order.id}',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          'Toko: ${order.shopId.isEmpty ? '-' : order.shopId}\n'
                          '${order.itemCount} item • ${_formatDate(order.createdDate)}',
                        ),
                        isThreeLine: true,
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              _formatCurrency(order.totalAmount),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              order.status.toUpperCase(),
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: Theme.of(context).colorScheme.primary,
                              ),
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
        ],
      ),
    );
  }
}