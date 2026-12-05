class ProductItemModel {
  final String id;
  final String code; // Kode QR / Barcode / SKU
  final String name;
  final int price;
  final int stock;

  const ProductItemModel({
    required this.id,
    required this.code,
    required this.name,
    required this.price,
    required this.stock,
  });

  factory ProductItemModel.fromMap(String id, Map<dynamic, dynamic> map) {
    return ProductItemModel(
      id: id,
      code: (map['code'] ?? map['sku'] ?? id).toString(),
      name: (map['name'] ?? '').toString(),
      price: (map['price'] as num?)?.toInt() ?? 0,
      stock: (map['stock'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'code': code,
      'sku': code,
      'name': name,
      'price': price,
      'stock': stock,
      'updatedAt': DateTime.now().millisecondsSinceEpoch,
    };
  }

  ProductItemModel copyWith({
    String? id,
    String? code,
    String? name,
    int? price,
    int? stock,
  }) {
    return ProductItemModel(
      id: id ?? this.id,
      code: code ?? this.code,
      name: name ?? this.name,
      price: price ?? this.price,
      stock: stock ?? this.stock,
    );
  }
}