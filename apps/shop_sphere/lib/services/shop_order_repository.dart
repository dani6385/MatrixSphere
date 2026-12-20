// D:\matrixsphere\apps\shop_sphere\lib\services\shop_order_repository.dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:shared_services/shared_services.dart';
import 'package:shop_sphere/presentations/screens/orders/widgets/shop_body.dart';


class ShopOrderRepository {
  ShopOrderRepository({
    FirebaseDatabase? database,
    FirebaseAuth? auth,
  })  : _db = database ?? FirebaseDatabase.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseDatabase _db;
  final FirebaseAuth _auth;

  String? _resolveOwnerUid(String? overrideUid) {
    final fromOverride = overrideUid?.trim();
    if (fromOverride != null && fromOverride.isNotEmpty) return fromOverride;

    final fromSession = matrixSessionAuth.shopUid?.trim();
    if (fromSession != null && fromSession.isNotEmpty) return fromSession;

    final fromAuth = _auth.currentUser?.uid.trim();
    if (fromAuth != null && fromAuth.isNotEmpty) return fromAuth;

    return null;
  }

  DatabaseReference? _ordersRef(String? overrideUid) {
    if (Firebase.apps.isEmpty) return null;
    final uid = _resolveOwnerUid(overrideUid);
    if (uid == null) return null;
    return _db.ref('shop_orders/$uid');
  }

  ShopOrderStatus _parseStatus(Object? raw) {
    final value = raw?.toString().trim().toLowerCase() ?? '';
    for (final status in ShopOrderStatus.values) {
      if (status.name.toLowerCase() == value) return status;
    }
    switch (value) {
      case 'paid':
      case 'confirmed':
        return ShopOrderStatus.processing;
      case 'completed':
      case 'done':
        return ShopOrderStatus.delivered;
      case 'canceled':
        return ShopOrderStatus.cancelled;
      default:
        return ShopOrderStatus.pending;
    }
  }

  Future<List<ShopOrderItem>> loadOrders({String? shopUid}) async {
    final ref = _ordersRef(shopUid);
    if (ref == null) return const [];

    final snapshot = await ref.get();
    if (!snapshot.exists || snapshot.value == null) return const [];

    final raw = snapshot.value;
    if (raw is! Map) return const [];

    final result = <ShopOrderItem>[];
    raw.forEach((key, value) {
      if (value is Map) {
        final map = Map<String, dynamic>.from(value);
        result.add(
          ShopOrderItem(
            id: (map['id'] ?? key).toString(),
            code: (map['code'] ?? map['orderCode'] ?? key).toString(),
            shopName: (map['shopName'] ?? 'Toko Matrix').toString(),
            summaryTitle: (map['summaryTitle'] ?? 'Pesanan Shop Sphere').toString(),
            itemCount: int.tryParse(map['itemCount']?.toString() ?? '') ?? 1,
            totalAmount: int.tryParse(map['totalAmount']?.toString() ?? '') ?? 0,
            status: _parseStatus(map['status']),
            courier: (map['courier'] ?? 'Reguler').toString(),
            createdAtLabel: (map['createdAtLabel'] ?? '-').toString(),
            trackingNumber: map['trackingNumber']?.toString(),
          ),
        );
      }
    });

    return result.reversed.toList();
  }

  Future<void> upsertOrder(ShopOrderItem order, {String? shopUid}) async {
    final ref = _ordersRef(shopUid);
    if (ref == null) return;

    await ref.child(order.id).set({
      'id': order.id,
      'code': order.code,
      'shopName': order.shopName,
      'summaryTitle': order.summaryTitle,
      'itemCount': order.itemCount,
      'totalAmount': order.totalAmount,
      'status': order.status.name,
      'courier': order.courier,
      'createdAtLabel': order.createdAtLabel,
      if (order.trackingNumber != null) 'trackingNumber': order.trackingNumber,
    });
  }
}
