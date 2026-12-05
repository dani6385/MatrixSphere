import 'package:shared_services/shared_services.dart';
import '../models/product_item_model.dart';

class ProductRtdbDatasource {
  final RtdbService _rtdbService;

  ProductRtdbDatasource({RtdbService? rtdbService})
      : _rtdbService = rtdbService ?? RtdbService();

  Stream<List<ProductItemModel>> watchProducts(String sellerId) {
    return _rtdbService.stream('seller_products/$sellerId').map((event) {
      final raw = event.snapshot.value;
      if (raw is! Map) return <ProductItemModel>[];

      final items = <ProductItemModel>[];
      raw.forEach((key, value) {
        if (value is Map) {
          items.add(ProductItemModel.fromMap(key.toString(), value));
        }
      });

      items.sort(
        (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
      );
      return items;
    });
  }

  Future<void> addProduct({
    required String sellerId,
    required ProductItemModel product,
  }) async {
    final docRef = _rtdbService.ref('seller_products/$sellerId').push();
    await docRef.set(product.toMap());
  }

  Future<void> updateProduct({
    required String sellerId,
    required ProductItemModel product,
  }) async {
    await _rtdbService
        .ref('seller_products/$sellerId/${product.id}')
        .update(product.toMap());
  }

  Future<void> addStockQuantity({
    required String sellerId,
    required ProductItemModel product,
    required int additionalQty,
  }) async {
    final nextStock = product.stock + additionalQty;
    await _rtdbService.ref('seller_products/$sellerId/${product.id}').update({
      'stock': nextStock < 0 ? 0 : nextStock,
      'updatedAt': DateTime.now().millisecondsSinceEpoch,
    });
  }
}