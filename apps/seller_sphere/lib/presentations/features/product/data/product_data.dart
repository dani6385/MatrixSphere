import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';

enum ProductStatusFilter { all, active, voucherWifi, lowStock, outOfStock, draft }

/// Model produk Seller Sphere yang diselaraskan dengan schema RTDB kanonik
/// `products/$shopId/$productId` (termasuk produk voucher WiFi yang dikirim
/// dari `admin_mikrotik`).
@immutable
class SellerProductItem {
  final String id;
  final String shopId;
  final String sku;
  final String name;
  final String category;
  final int price;
  final int stock;
  final int sold;
  final bool isActive;
  final bool isDraft;
  final String? imageUrl;
  final String productType; // 'general' | 'mikrotik_voucher'
  final bool allowOfflineDirect;
  final bool redeemableInClientConnect;
  final String? mikrotikProfile;
  final String? mikrotikDuration;
  final String? mikrotikQuotaLabel;
  final String? mikrotikSpeedLimit;

  const SellerProductItem({
    required this.id,
    required this.shopId,
    required this.sku,
    required this.name,
    required this.category,
    required this.price,
    required this.stock,
    this.sold = 0,
    this.isActive = true,
    this.isDraft = false,
    this.imageUrl,
    this.productType = 'general',
    this.allowOfflineDirect = false,
    this.redeemableInClientConnect = false,
    this.mikrotikProfile,
    this.mikrotikDuration,
    this.mikrotikQuotaLabel,
    this.mikrotikSpeedLimit,
  });

  bool get isMikrotikVoucher => productType == 'mikrotik_voucher';
  bool get isOutOfStock => stock <= 0;
  bool get isLowStock => stock > 0 && stock <= 5;

  SellerProductItem copyWith({
    String? id,
    String? shopId,
    String? sku,
    String? name,
    String? category,
    int? price,
    int? stock,
    int? sold,
    bool? isActive,
    bool? isDraft,
    String? imageUrl,
    String? productType,
    bool? allowOfflineDirect,
    bool? redeemableInClientConnect,
    String? mikrotikProfile,
    String? mikrotikDuration,
    String? mikrotikQuotaLabel,
    String? mikrotikSpeedLimit,
  }) {
    return SellerProductItem(
      id: id ?? this.id,
      shopId: shopId ?? this.shopId,
      sku: sku ?? this.sku,
      name: name ?? this.name,
      category: category ?? this.category,
      price: price ?? this.price,
      stock: stock ?? this.stock,
      sold: sold ?? this.sold,
      isActive: isActive ?? this.isActive,
      isDraft: isDraft ?? this.isDraft,
      imageUrl: imageUrl ?? this.imageUrl,
      productType: productType ?? this.productType,
      allowOfflineDirect: allowOfflineDirect ?? this.allowOfflineDirect,
      redeemableInClientConnect:
          redeemableInClientConnect ?? this.redeemableInClientConnect,
      mikrotikProfile: mikrotikProfile ?? this.mikrotikProfile,
      mikrotikDuration: mikrotikDuration ?? this.mikrotikDuration,
      mikrotikQuotaLabel: mikrotikQuotaLabel ?? this.mikrotikQuotaLabel,
      mikrotikSpeedLimit: mikrotikSpeedLimit ?? this.mikrotikSpeedLimit,
    );
  }

  factory SellerProductItem.fromRtdbMap({
    required String id,
    required String fallbackShopId,
    required Map<dynamic, dynamic> map,
  }) {
    int parseInt(Object? raw, {int fallback = 0}) {
      if (raw is int) return raw;
      if (raw is num) return raw.toInt();
      return int.tryParse('$raw') ?? fallback;
    }

    String? readNonEmpty(Object? raw) {
      if (raw == null) return null;
      final value = raw.toString().trim();
      return value.isEmpty ? null : value;
    }

    final mikrotikMap = map['mikrotik'] is Map
        ? Map<dynamic, dynamic>.from(map['mikrotik'] as Map)
        : const <dynamic, dynamic>{};

    final rawCategory = readNonEmpty(map['category']) ?? 'Umum';
    final rawType = readNonEmpty(map['productType']) ??
        (rawCategory.toLowerCase().contains('voucher')
            ? 'mikrotik_voucher'
            : 'general');

    return SellerProductItem(
      id: readNonEmpty(map['id']) ?? id,
      shopId: readNonEmpty(map['shopId']) ?? fallbackShopId,
      sku: readNonEmpty(map['sku']) ?? id.toUpperCase(),
      name: readNonEmpty(map['name']) ?? id,
      category: rawCategory,
      price: parseInt(map['price']),
      stock: parseInt(map['stock']),
      sold: parseInt(map['sold']),
      isActive: map['isActive'] != false,
      isDraft: map['isDraft'] == true,
      imageUrl: readNonEmpty(map['imageUrl'] ?? map['photoUrl']),
      productType: rawType,
      allowOfflineDirect: map['allowOfflineDirect'] == true,
      redeemableInClientConnect: map['redeemableInClientConnect'] == true,
      mikrotikProfile: readNonEmpty(mikrotikMap['profile']),
      mikrotikDuration: readNonEmpty(mikrotikMap['duration']),
      mikrotikQuotaLabel: readNonEmpty(mikrotikMap['quotaLabel']),
      mikrotikSpeedLimit: readNonEmpty(mikrotikMap['speedLimit']),
    );
  }

  Map<String, Object?> toRtdbMap({bool isNew = false}) {
    return <String, Object?>{
      'id': id,
      'shopId': shopId,
      'sku': sku,
      'name': name,
      'category': category,
      'price': price,
      'stock': stock,
      'sold': sold,
      'isActive': isActive,
      'isDraft': isDraft,
      if (imageUrl != null && imageUrl!.trim().isNotEmpty)
        'imageUrl': imageUrl!.trim(),
      'productType': productType,
      'allowOfflineDirect': allowOfflineDirect,
      'redeemableInClientConnect': redeemableInClientConnect,
      if (isMikrotikVoucher)
        'mikrotik': <String, Object?>{
          if (mikrotikProfile != null && mikrotikProfile!.isNotEmpty)
            'profile': mikrotikProfile,
          if (mikrotikDuration != null && mikrotikDuration!.isNotEmpty)
            'duration': mikrotikDuration,
          if (mikrotikQuotaLabel != null && mikrotikQuotaLabel!.isNotEmpty)
            'quotaLabel': mikrotikQuotaLabel,
          if (mikrotikSpeedLimit != null && mikrotikSpeedLimit!.isNotEmpty)
            'speedLimit': mikrotikSpeedLimit,
        },
      if (isNew) 'createdAt': ServerValue.timestamp,
      'updatedAt': ServerValue.timestamp,
    };
  }
}

class ProductData {
  ProductData._();

  static const List<String> categories = <String>[
    'Semua',
    'Voucher WiFi',
    'Topup Internet',
    'Elektronik',
    'Peralatan',
    'Aksesoris',
    'Jasa & Modul',
  ];

  static String formatRupiah(int amount) {
    final s = amount.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buffer.write('.');
      buffer.write(s[i]);
    }
    return 'Rp ${buffer.toString()}';
  }
}
