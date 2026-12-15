// matrixsphere/apps/seller_sphere/lib/models/product_item_model.dart
class ProductItemModel {
  static const int maxImages = 5;

  final String id;
  final String shopId;
  final String code;
  final String name;
  final int price;
  final int stock;
  final List<String> imageUrls;

  const ProductItemModel({
    required this.id,
    required this.shopId,
    required this.code,
    required this.name,
    required this.price,
    required this.stock,
    this.imageUrls = const [],
  });

  factory ProductItemModel.fromMap(String id, Map<dynamic, dynamic> map) {
    final rawImages = map['imageUrls'] ?? map['images'];
    final parsedImages = <String>[];

    if (rawImages is List) {
      for (final item in rawImages) {
        if (item != null && item.toString().trim().isNotEmpty) {
          parsedImages.add(item.toString().trim());
        }
      }
    } else if (rawImages is Map) {
      rawImages.forEach((_, value) {
        if (value != null && value.toString().trim().isNotEmpty) {
          parsedImages.add(value.toString().trim());
        }
      });
    }

    return ProductItemModel(
      id: id,
      shopId: (map['shopId'] ?? '').toString(),
      code: (map['code'] ?? map['sku'] ?? id).toString(),
      name: (map['name'] ?? '').toString(),
      price: (map['price'] as num?)?.toInt() ?? 0,
      stock: (map['stock'] as num?)?.toInt() ?? 0,
      imageUrls: parsedImages.take(maxImages).toList(),
    );
  }

  Map<String, Object?> toMap() {
    final limitedImages = imageUrls.take(maxImages).toList();
    return {
      'shopId': shopId,
      'code': code,
      'sku': code,
      'name': name,
      'price': price,
      'sellingPrice': price,
      'stock': stock,
      'soldCount': 0,
      'imageUrls': limitedImages,
      'updatedAt': DateTime.now().millisecondsSinceEpoch,
    };
  }

  ProductItemModel copyWith({
    String? id,
    String? shopId,
    String? code,
    String? name,
    int? price,
    int? stock,
    List<String>? imageUrls,
  }) {
    return ProductItemModel(
      id: id ?? this.id,
      shopId: shopId ?? this.shopId,
      code: code ?? this.code,
      name: name ?? this.name,
      price: price ?? this.price,
      stock: stock ?? this.stock,
      imageUrls: imageUrls ?? this.imageUrls,
    );
  }
}
