// matrixsphere/apps/seller_sphere/lib/data/product_rtdb_datasource.dart
import 'package:shared_services/shared_services.dart';
import '../models/product_item_model.dart';

class ProductRtdbDatasource {
  final RtdbService _rtdbService;

  ProductRtdbDatasource({RtdbService? rtdbService})
    : _rtdbService = rtdbService ?? RtdbService();

  /// Mengambil `shopId` milik seller dari node `seller_sphere/$uid`,
  /// `matrix_shop_approvals/$uid`, `users/$uid`, atau `shops` berdasarkan `ownerUid`.
  Future<String?> resolveOwnedShopId({String? sellerId}) async {
    final uid = (sellerId != null && sellerId.trim().isNotEmpty)
        ? sellerId.trim()
        : _rtdbService.currentUid;
    if (uid == null || uid.isEmpty) return null;

    for (final path in [
      'seller_sphere/$uid',
      'matrix_shop_approvals/$uid',
      'users/$uid',
    ]) {
      final profile = await _rtdbService.getMap(path);
      final directShopId = profile?['shopId']?.toString().trim();
      if (directShopId != null && directShopId.isNotEmpty) {
        return directShopId;
      }
    }

    final shopsMap = await _rtdbService.getMap('shops');
    if (shopsMap != null) {
      for (final entry in shopsMap.entries) {
        final data = entry.value;
        if (data is Map && data['ownerUid']?.toString() == uid) {
          return entry.key.toString();
        }
      }
    }

    return null;
  }

  Stream<List<ProductItemModel>> watchProducts({required String shopId}) {
    return watchProductsByShop(shopId);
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
      throw StateError('shopId kosong. Pastikan toko sudah terdaftar.');
    }
    final payload = <String, Object?>{
      ...product.toMap(),
      'shopId': product.shopId.trim(),
      'createdAt': DateTime.now().millisecondsSinceEpoch,
      'updatedAt': DateTime.now().millisecondsSinceEpoch,
    };
    await _rtdbService.pushData('products', payload);
  }

  Future<void> updateProduct(ProductItemModel product) async {
    if (product.id.trim().isEmpty || product.shopId.trim().isEmpty) {
      throw StateError('ID produk atau shopId tidak valid.');
    }
    final payload = <String, Object?>{
      ...product.toMap(),
      'shopId': product.shopId.trim(),
      'updatedAt': DateTime.now().millisecondsSinceEpoch,
    };
    await _rtdbService.updateData('products/${product.id}', payload);
  }

  Future<void> addStockQuantity({
    required ProductItemModel product,
    required int additionalQty,
  }) async {
    if (product.id.trim().isEmpty) {
      throw StateError('ID produk tidak valid.');
    }
    final nextStock = product.stock + additionalQty;
    await _rtdbService.updateData('products/${product.id}', {
      'stock': nextStock < 0 ? 0 : nextStock,
      'updatedAt': DateTime.now().millisecondsSinceEpoch,
    });
  }
}
