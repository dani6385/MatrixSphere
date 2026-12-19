// D:\matrixsphere\apps\shop_sphere\lib\services\shop_cart_repository.dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:shared_services/shared_services.dart';
import 'package:shop_sphere/presentations/screens/carts/widgets/shop_body.dart';


class ShopCartRepository {
  ShopCartRepository({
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

  DatabaseReference? _cartRef(String? overrideUid) {
    if (Firebase.apps.isEmpty) return null;
    final uid = _resolveOwnerUid(overrideUid);
    if (uid == null) return null;
    return _db.ref('shop_carts/$uid/items');
  }

  Future<List<ShopCartItem>> loadItems({String? shopUid}) async {
    final ref = _cartRef(shopUid);
    if (ref == null) return const [];

    final snapshot = await ref.get();
    if (!snapshot.exists || snapshot.value == null) return const [];

    final raw = snapshot.value;
    if (raw is! Map) return const [];

    final result = <ShopCartItem>[];
    raw.forEach((key, value) {
      if (value is Map) {
        final map = Map<String, dynamic>.from(value);
        result.add(
          ShopCartItem(
            id: (map['id'] ?? key).toString(),
            name: (map['name'] ?? 'Produk').toString(),
            variant: map['variant']?.toString(),
            shopName: map['shopName']?.toString(),
            price: int.tryParse(map['price']?.toString() ?? '') ?? 0,
            quantity: int.tryParse(map['quantity']?.toString() ?? '') ?? 1,
            selected: map['selected'] is bool ? map['selected'] as bool : true,
            imageUrl: map['imageUrl']?.toString(),
          ),
        );
      }
    });
    return result;
  }

  Future<void> saveItems(List<ShopCartItem> items, {String? shopUid}) async {
    final ref = _cartRef(shopUid);
    if (ref == null) return;

    final payload = <String, dynamic>{
      for (final item in items)
        item.id: {
          'id': item.id,
          'name': item.name,
          if (item.variant != null) 'variant': item.variant,
          if (item.shopName != null) 'shopName': item.shopName,
          'price': item.price,
          'quantity': item.quantity,
          'selected': item.selected,
          if (item.imageUrl != null) 'imageUrl': item.imageUrl,
        },
    };
    await ref.set(payload);
  }

  Future<void> clearItems({String? shopUid}) async {
    final ref = _cartRef(shopUid);
    if (ref == null) return;
    await ref.remove();
  }
}
