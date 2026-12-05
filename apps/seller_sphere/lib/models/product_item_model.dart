//lib/models/product_item_model.dart
class ProductItemModel {
  final String id;
  final String shopId;
  final String code; // Kode QR / Barcode / SKU
  final String name;
  final int price;
  final int stock;

  const ProductItemModel({
    required this.id,
    required this.shopId,
    required this.code,
    required this.name,
    required this.price,
    required this.stock,
  });

  factory ProductItemModel.fromMap(String id, Map<dynamic, dynamic> map) {
    return ProductItemModel(
      id: id,
      shopId: (map['shopId'] ?? '').toString(),
      code: (map['code'] ?? map['sku'] ?? id).toString(),
      name: (map['name'] ?? '').toString(),
      price: (map['price'] as num?)?.toInt() ?? 0,
      stock: (map['stock'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'shopId': shopId,
      'code': code,
      'sku': code,
      'name': name,
      'price': price,
      'sellingPrice': price,
      'stock': stock,
      'soldCount': 0,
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
  }) {
    return ProductItemModel(
      id: id ?? this.id,
      shopId: shopId ?? this.shopId,
      code: code ?? this.code,
      name: name ?? this.name,
      price: price ?? this.price,
      stock: stock ?? this.stock,
    );
  }
}