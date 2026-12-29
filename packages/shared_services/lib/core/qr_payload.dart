import 'dart:convert';

/// Hasil parsing payload QR / barcode produk.
class ScannedProductQr {
  final String? shopId;
  final String productId;
  final String? name;
  final int? price;
  final String? imageUrl;

  const ScannedProductQr({
    this.shopId,
    required this.productId,
    this.name,
    this.price,
    this.imageUrl,
  });
}

/// Hasil parsing payload QR identitas user / calon pekerja Seller & Matrix.
class ScannedUserQr {
  final String uid;
  final String? employeeId;
  final String? shopId;
  final String? name;

  const ScannedUserQr({
    required this.uid,
    this.employeeId,
    this.shopId,
    this.name,
  });

  Map<String, String> toStringMap() => <String, String>{
        'uid': uid,
        if (employeeId != null) 'employeeId': employeeId!,
        if (shopId != null) 'shopId': shopId!,
        if (name != null) 'name': name!,
      };
}

/// Membuat payload QR JSON standar untuk produk.
String buildProductQrPayload({
  required String productId,
  String? shopId,
  String? name,
  int? price,
  String? imageUrl,
}) {
  final map = <String, Object?>{
    'productId': productId.trim(),
    if (shopId != null && shopId.trim().isNotEmpty) 'shopId': shopId.trim(),
    if (name != null && name.trim().isNotEmpty) 'name': name.trim(),
    if (price != null) 'price': price,
    if (imageUrl != null && imageUrl.trim().isNotEmpty)
      'imageUrl': imageUrl.trim(),
  };
  return jsonEncode(map);
}

/// Membuat payload QR JSON standar untuk user / pekerja (non-rahasia, tanpa token/password).
String buildUserQrPayload({
  required String uid,
  String? employeeId,
  String? shopId,
  String? name,
}) {
  final map = <String, String>{
    'uid': uid.trim(),
    if (employeeId != null && employeeId.trim().isNotEmpty)
      'employeeId': employeeId.trim(),
    if (shopId != null && shopId.trim().isNotEmpty) 'shopId': shopId.trim(),
    if (name != null && name.trim().isNotEmpty) 'name': name.trim(),
  };
  return jsonEncode(map);
}

/// Mem-parse payload QR/barcode produk dari berbagai format:
/// - JSON: `{"shopId":"...","productId":"...","sku":"...","name":"...","price":10000}`
/// - Delimiter `:`: `shopId:productId`
/// - Teks polos: `productId` atau `sku`
ScannedProductQr? parseScannedProductQr(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return null;

  try {
    final decoded = jsonDecode(trimmed);
    if (decoded is Map) {
      final productId =
          (decoded['productId'] ?? decoded['id'] ?? decoded['sku'] ?? '')
              .toString()
              .trim();
      if (productId.isEmpty) return null;

      final shopId = (decoded['shopId'] ?? decoded['shop_id'] ?? '')
          .toString()
          .trim();
      final rawPrice = decoded['price'];
      final price = rawPrice is int
          ? rawPrice
          : rawPrice is num
              ? rawPrice.toInt()
              : int.tryParse(rawPrice?.toString() ?? '');

      return ScannedProductQr(
        shopId: shopId.isEmpty ? null : shopId,
        productId: productId,
        name: decoded['name']?.toString().trim(),
        price: price,
        imageUrl: (decoded['imageUrl'] ?? decoded['photoUrl'])
            ?.toString()
            .trim(),
      );
    }
  } catch (_) {
    // Bukan JSON: lanjut cek format "shopId:productId" atau kode polos.
  }

  if (trimmed.contains(':')) {
    final parts = trimmed.split(':');
    if (parts.length >= 2) {
      final shopId = parts[0].trim();
      final productId = parts.sublist(1).join(':').trim();
      if (productId.isNotEmpty) {
        return ScannedProductQr(
          shopId: shopId.isEmpty ? null : shopId,
          productId: productId,
        );
      }
    }
  }

  return ScannedProductQr(productId: trimmed);
}

/// Mem-parse payload QR identitas user / pekerja dari format:
/// - JSON: `{"uid":"...","employeeId":"...","shopId":"...","name":"..."}`
///   (mendukung alias `buyerId`/`shopUid`, `empId`, `shop_id`, `displayName`)
/// - Teks polos: langsung dianggap sebagai `uid`.
ScannedUserQr? parseUserQrPayload(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return null;

  String? clean(Object? value) {
    if (value == null) return null;
    final text = value.toString().trim();
    return text.isEmpty ? null : text;
  }

  try {
    final decoded = jsonDecode(trimmed);
    if (decoded is Map) {
      final uid = clean(
        decoded['uid'] ?? decoded['buyerId'] ?? decoded['shopUid'],
      );
      if (uid == null) return null;

      return ScannedUserQr(
        uid: uid,
        employeeId: clean(decoded['employeeId'] ?? decoded['empId']),
        shopId: clean(decoded['shopId'] ?? decoded['shop_id']),
        name: clean(decoded['name'] ?? decoded['displayName']),
      );
    }
  } catch (_) {
    // Bukan JSON: perlakukan teks polos langsung sebagai UID.
  }

  return ScannedUserQr(uid: trimmed);
}
