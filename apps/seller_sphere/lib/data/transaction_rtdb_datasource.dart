import 'package:firebase_database/firebase_database.dart';
import '../models/transaction_models.dart';

class TransactionRtdbDatasource {
  final DatabaseReference _db;

  TransactionRtdbDatasource({DatabaseReference? db})
      : _db = db ?? FirebaseDatabase.instance.ref();

  Stream<List<SellerProductItem>> watchProducts(String sellerId) {
    return _db.child('seller_products/$sellerId').onValue.map((event) {
      final raw = event.snapshot.value;
      if (raw is! Map) return <SellerProductItem>[];

      final list = <SellerProductItem>[];
      raw.forEach((key, value) {
        if (value is Map) {
          list.add(SellerProductItem.fromMap(key.toString(), value));
        }
      });
      return list;
    });
  }

  Stream<List<SellerOrderSummary>> watchOrders(String sellerId) {
    return _db.child('seller_orders/$sellerId').onValue.map((event) {
      final raw = event.snapshot.value;
      if (raw is! Map) return <SellerOrderSummary>[];

      final list = <SellerOrderSummary>[];
      raw.forEach((key, value) {
        if (value is Map) {
          list.add(SellerOrderSummary.fromMap(key.toString(), value));
        }
      });
      return list;
    });
  }

  Future<void> saveTransaction({
    required String sellerId,
    required List<CartEntry> items,
  }) async {
    if (items.isEmpty) {
      throw Exception('Keranjang transaksi masih kosong.');
    }

    final totalAmount = items.fold<int>(0, (sum, e) => sum + e.subtotal);
    final itemCount = items.fold<int>(0, (sum, e) => sum + e.qty);

    final txRef = _db.child('seller_transactions/$sellerId').push();
    await txRef.set({
      'createdAt': ServerValue.timestamp,
      'totalAmount': totalAmount,
      'itemCount': itemCount,
      'items': {
        for (final entry in items)
          entry.product.id: {
            'sku': entry.product.sku,
            'name': entry.product.name,
            'price': entry.product.price,
            'qty': entry.qty,
            'subtotal': entry.subtotal,
          },
      },
    });

    // Update stok tiap produk
    for (final entry in items) {
      final stockRef =
          _db.child('seller_products/$sellerId/${entry.product.id}/stock');
      await stockRef.runTransaction((current) {
        final currentStock = (current as num?)?.toInt() ?? entry.product.stock;
        final nextStock = currentStock - entry.qty;
        return Transaction.success(nextStock < 0 ? 0 : nextStock);
      });
    }
  }
}