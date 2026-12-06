import 'package:shared_services/firebase/rtdb_service.dart';
import '../models/product_item_model.dart';

class ProductRtdbDatasource {
  final RtdbService _rtdbService;

  ProductRtdbDatasource({RtdbService? rtdbService})
      : _rtdbService = rtdbService ?? RtdbService();

  /// Mengambil shopId milik seller yang sedang login dari
  /// `members/seller_sphere/$uid/shopId` (atau `shopUid`).
  Future<String?> resolveOwnedShopId({String? sellerId}) async {
    final uid = (sellerId ?? _rtdbService.currentUid)?.trim();
    if (uid == null || uid.isEmpty) return null;

    final sellerProfile = await _rtdbService.getMap(
      'members/seller_sphere/$uid',
    );
    final directShopId = (sellerProfile?['shopId'] ??
            sellerProfile?['shopUid'])
        ?.toString()
        .trim();
    if (directShopId != null && directShopId.isNotEmpty) {
      return directShopId;
    }

    // Fallback ke node `shops/$uid` jika key toko menggunakan UID seller
    final directShopByUid = await _rtdbService.getMap('shops/$uid');
    if (directShopByUid != null) {
      return uid;
    }

    return null;
  }

  Stream<List<ProductItemModel>> watchProductsByShop(String shopId) {
    final cleanShopId = shopId.trim();
    if (cleanShopId.isEmpty) {
      return Stream.value(const <ProductItemModel>[]);
    }

    return _rtdbService
        .watchList<ProductItemModel>(
          'products',
          orderByChild: 'shopId',
          equalTo: cleanShopId,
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