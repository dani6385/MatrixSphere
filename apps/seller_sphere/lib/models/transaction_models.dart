class SellerProductItem {
  final String id;
  final String sku;
  final String name;
  final int price;
  final int stock;

  const SellerProductItem({
    required this.id,
    required this.sku,
    required this.name,
    required this.price,
    required this.stock,
  });

  factory SellerProductItem.fromMap(String id, Map<dynamic, dynamic> map) {
    return SellerProductItem(
      id: id,
      sku: (map['sku'] ?? '').toString(),
      name: (map['name'] ?? '').toString(),
      price: (map['price'] as num?)?.toInt() ?? 0,
      stock: (map['stock'] as num?)?.toInt() ?? 0,
    );
  }
}

class CartEntry {
  final SellerProductItem product;
  final int qty;

  const CartEntry({
    required this.product,
    required this.qty,
  });

  int get subtotal => product.price * qty;

  CartEntry copyWith({SellerProductItem? product, int? qty}) {
    return CartEntry(
      product: product ?? this.product,
      qty: qty ?? this.qty,
    );
  }
}

class SellerOrderSummary {
  final String orderId;
  final String buyerName;
  final String status;
  final int totalAmount;
  final int itemCount;

  const SellerOrderSummary({
    required this.orderId,
    required this.buyerName,
    required this.status,
    required this.totalAmount,
    required this.itemCount,
  });

  factory SellerOrderSummary.fromMap(String id, Map<dynamic, dynamic> map) {
    return SellerOrderSummary(
      orderId: id,
      buyerName: (map['buyerName'] ?? 'Pembeli').toString(),
      status: (map['status'] ?? 'Menunggu').toString(),
      totalAmount: (map['totalAmount'] as num?)?.toInt() ?? 0,
      itemCount: (map['itemCount'] as num?)?.toInt() ?? 0,
    );
  }
}