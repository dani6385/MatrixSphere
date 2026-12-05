import 'package:shared_services/firebase/rtdb_service.dart';
import '../models/product_item_model.dart';

class ProductRtdbDatasource {
  final RtdbService _rtdbService;

  ProductRtdbDatasource({RtdbService? rtdbService})
      : _rtdbService = rtdbService ?? RtdbService();

  /// Mengambil shopId milik seller yang sedang login dari `seller_sphere/$uid/shopId`,
  /// lalu fallback ke `shops` berdasarkan `ownerUid` jika diperlukan.
  Future<String?> resolveOwnedShopId({String? sellerId}) async {
    final uid = sellerId ?? _rtdbService.currentUid;
    if (uid == null || uid.isEmpty) return null;

    final sellerProfile = await _rtdbService.getMap('seller_sphere/$uid');
    final directShopId = sellerProfile?['shopId']?.toString().trim();
    if (directShopId != null && directShopId.isNotEmpty) {
      return directShopId;
    }

    final shopsMap = await _rtdbService.getMap('shops');
    if (shopsMap == null) return null;

    for (final entry in shopsMap.entries) {
      final data = entry.value;
      if (data is Map && data['ownerUid']?.toString() == uid) {
        return entry.key;
      }
    }
    return null;
  }

  Stream<List<ProductItemModel>> watchProductsByShop(String shopId) {
    return _rtdbService
        .watchList<ProductItemModel>(
          'products',
          orderByChild: 'shopId',
          equalTo: shopId,
          fromMap: (json, key) => ProductItemModel.fromMap(key, json),
        )
        .map((items) {
      items.sort(
        (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
      );
      return items;
    });
  }

  Future<void> addProduct(ProductItemModel product) async {
    if (product.shopId.trim().isEmpty) {
      throw StateError('shopId kosong. Pastikan toko sudah terdaftar di shops.');
    }
    await _rtdbService.pushData('products', product.toMap());
  }

  Future<void> updateProduct(ProductItemModel product) async {
    if (product.id.trim().isEmpty || product.shopId.trim().isEmpty) {
      throw StateError('ID produk atau shopId tidak valid.');
    }
    await _rtdbService.updateData('products/${product.id}', product.toMap());
  }

  Future<void> addStockQuantity({
    required ProductItemModel product,
    required int additionalQty,
  }) async {
    final nextStock = product.stock + additionalQty;
    await _rtdbService.updateData('products/${product.id}', {
      'stock': nextStock < 0 ? 0 : nextStock,
      'updatedAt': DateTime.now().millisecondsSinceEpoch,
    });
  }
}