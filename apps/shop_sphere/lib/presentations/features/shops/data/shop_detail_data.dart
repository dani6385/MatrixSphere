import 'package:flutter/foundation.dart';

/// Ringkasan informasi toko untuk halaman Detail Toko pembeli.
@immutable
class ShopDetailInfo {
  final String shopId;
  final String name;
  final String category;
  final String tagline;
  final String address;
  final String city;
  final String phone;
  final String bannerUrl;
  final String logoUrl;
  final bool verified;
  final double? distanceKm;

  const ShopDetailInfo({
    required this.shopId,
    required this.name,
    this.category = '',
    this.tagline = '',
    this.address = '',
    this.city = '',
    this.phone = '',
    this.bannerUrl = '',
    this.logoUrl = '',
    this.verified = false,
    this.distanceKm,
  });

  factory ShopDetailInfo.fromMap(
    Map<String, dynamic> raw, {
    required String fallbackShopId,
  }) {
    final profile = raw['company_profile'] is Map
        ? Map<String, dynamic>.from(raw['company_profile'] as Map)
        : const <String, dynamic>{};

    String pick(List<Object?> candidates) {
      for (final item in candidates) {
        final text = item?.toString().trim() ?? '';
        if (text.isNotEmpty) return text;
      }
      return '';
    }

    final shopId = pick([raw['id'], raw['shopId'], fallbackShopId]);
    final name = pick([
      raw['shopName'],
      raw['name'],
      profile['name'],
      'Toko $shopId',
    ]);
    final distanceRaw = raw['_distanceKm'];
    final distanceKm = distanceRaw is num
        ? distanceRaw.toDouble()
        : double.tryParse(distanceRaw?.toString() ?? '');

    return ShopDetailInfo(
      shopId: shopId,
      name: name,
      category: pick([raw['category'], raw['kategori'], profile['industry']]),
      tagline: pick([raw['tagline'], profile['tagline'], profile['about']]),
      address: pick([raw['address'], profile['address']]),
      city: pick([raw['city']]),
      phone: pick([raw['phoneNumber'], raw['phone'], profile['phone']]),
      bannerUrl: pick([
        raw['bannerUrl'],
        raw['banner_url'],
        profile['bannerUrl'],
        profile['banner_url'],
      ]),
      logoUrl: pick([
        raw['photoUrl'],
        raw['logoUrl'],
        raw['logoPhotoUrl'],
        profile['logoUrl'],
        profile['logoPhotoUrl'],
        profile['photoUrl'],
      ]),
      verified: raw['verified'] == true,
      distanceKm: distanceKm,
    );
  }
}

/// Model item produk katalog yang dibaca dari RTDB `products/$shopId`.
@immutable
class ShopProductItem {
  final String id;
  final String name;
  final int price;
  final int stock;
  final String category;
  final String description;
  final String imageUrl;
  final bool active;

  const ShopProductItem({
    required this.id,
    required this.name,
    required this.price,
    this.stock = 0,
    this.category = '',
    this.description = '',
    this.imageUrl = '',
    this.active = true,
  });

  bool get isInStock => stock > 0;

  factory ShopProductItem.fromMap(Map<String, dynamic> raw, String key) {
    int parseInt(Object? value, {int fallback = 0}) {
      if (value is int) return value;
      if (value is num) return value.toInt();
      if (value is String) {
        final cleaned = value.trim().replaceAll(RegExp(r'[^0-9.-]'), '');
        return int.tryParse(cleaned) ??
            double.tryParse(cleaned)?.toInt() ??
            fallback;
      }
      return fallback;
    }

    String pick(List<Object?> candidates) {
      for (final item in candidates) {
        final text = item?.toString().trim() ?? '';
        if (text.isNotEmpty) return text;
      }
      return '';
    }

    final rawStock = raw['stock'] ?? raw['qty'] ?? raw['quantity'];
    final stock = rawStock == null ? 99 : parseInt(rawStock, fallback: 0);

    return ShopProductItem(
      id: pick([raw['id'], key]),
      name: pick([raw['name'], raw['title'], 'Produk']),
      price: parseInt(raw['price'] ?? raw['harga']),
      stock: stock < 0 ? 0 : stock,
      category: pick([raw['category'], raw['kategori']]),
      description: pick([raw['description'], raw['deskripsi']]),
      imageUrl: pick([
        raw['imageUrl'],
        raw['image_url'],
        raw['photoUrl'],
        raw['thumbnailUrl'],
      ]),
      active: raw['active'] != false && raw['isActive'] != false,
    );
  }
}

String formatShopRupiah(int amount) {
  final str = amount.toString();
  final buffer = StringBuffer();
  for (int i = 0; i < str.length; i++) {
    final posFromRight = str.length - i;
    buffer.write(str[i]);
    if (posFromRight > 1 && posFromRight % 3 == 1) {
      buffer.write('.');
    }
  }
  return 'Rp $buffer';
}
