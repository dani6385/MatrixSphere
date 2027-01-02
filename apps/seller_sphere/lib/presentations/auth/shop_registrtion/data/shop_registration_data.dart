import 'package:flutter/material.dart';

/// Data master & payload pendaftaran toko Seller Sphere.
///
/// Seluruh field diselaraskan dengan skema Firebase RTDB pada:
/// - `shopId/{shopId}`
/// - `uid_access/{ownerUid}/ownedShops/{shopId}`
/// sehingga langsung terbaca oleh `SystemBody` (Divisi 9 Approval Toko),
/// `ShopApprovalDetailScreen`, dan `SellerRoleGuard`.
@immutable
class ShopRegistrationPayload {
  final String shopId;
  final String appKey;
  final String ownerUid;
  final String shopName;
  final String category;
  final String email;
  final String phoneNumber;
  final String address;
  final String city;
  final String tagline;
  final double? latitude;
  final double? longitude;
  final bool requestVoucherSalesAccount;
  final String submittedAtIso;

  const ShopRegistrationPayload({
    required this.shopId,
    this.appKey = 'seller_sphere',
    required this.ownerUid,
    required this.shopName,
    required this.category,
    required this.email,
    required this.phoneNumber,
    required this.address,
    required this.city,
    this.tagline = '',
    this.latitude,
    this.longitude,
    this.requestVoucherSalesAccount = false,
    required this.submittedAtIso,
  });

  String get salesAccountId => 'SALES_$shopId';
  String get slug => ShopRegistrationData.slugifyShopName(shopName);

  /// Payload gabungan untuk node `shopId/{shopId}`.
  /// `shopId` dibuat otomatis via `push().key` (independen dari `ownerUid`
  /// dan `shopName`), sehingga nama toko bebas diubah dan toko tetap bisa
  /// dipindahtangankan/dijual oleh pemilik.
  /// `verified` selalu `false` dan `status` selalu `'pending'` agar hanya
  /// Divisi 9 (Approval Toko) Matrix Sphere yang dapat menyetujuinya.
  Map<String, Object?> toShopMap() => toSellerMap();

  /// Payload untuk node `shopId/{shopId}` (alias kompatibilitas).
  Map<String, Object?> toSellerMap() {
    return <String, Object?>{
      'shopId': shopId,
      'appKey': appKey,
      'slug': slug,
      'name': shopName,
      'ownerId': ownerUid,
      'ownerUid': ownerUid,
      'category': category,
      'email': email,
      'phoneNumber': phoneNumber,
      'address': address,
      'city': city,
      'latitude': ?latitude,
      'longitude': ?longitude,
      if (tagline.isNotEmpty) 'tagline': tagline,
      if (requestVoucherSalesAccount) 'salesAccountId': salesAccountId,
      if (requestVoucherSalesAccount)
        'sales_accounts': <String, Object?>{
          'accountId': salesAccountId,
          'ownerUid': ownerUid,
          'status': 'pending',
          'active': false,
          'verified': false,
          'canUploadVoucherSales': false,
          'updatedAt': submittedAtIso,
          'members': <String, Object?>{
            ownerUid: <String, Object?>{
              'active': false,
              'verified': false,
              'canUploadVoucherSales': false,
            },
          },
        },
      'status': 'pending',
      'verified': false,
      'active': false,
      'createdAt': submittedAtIso,
      'updatedAt': submittedAtIso,
      'company_profile': <String, Object?>{
        'name': shopName,
        'email': email,
        'phone': phoneNumber,
        'address': '$address, $city',
        'latitude': ?latitude,
        'longitude': ?longitude,
        'industry': category,
        'tagline': tagline,
        'updatedAt': submittedAtIso,
      },
    };
  }

  /// Deprecated: gunakan [toShopMap] karena data kini terpusat di `shopId/{shopId}`.
  Map<String, Object?> toSellerSphereShopMap() {
    return <String, Object?>{
      'shopId': shopId,
      'name': shopName,
      'ownerUid': ownerUid,
      'category': category,
      'status': 'pending',
      'verified': false,
      'createdAt': submittedAtIso,
      'updatedAt': submittedAtIso,
    };
  }
}

class ShopRegistrationData {
  ShopRegistrationData._();

  static const List<String> categories = <String>[
    'Sembako & Kebutuhan Pokok',
    'Elektronik & IoT',
    'Retail / Toko Umum',
    'Jasa & Instalasi',
    'Aksesoris Jaringan',
    'Voucher WiFi & ISP',
    'Lainnya',
  ];

  /// Mengubah nama toko menjadi slug huruf kecil dengan pemisah `-`
  /// (mis. `"Berkah Jaya Mart"` -> `"berkah-jaya-mart"`), hanya untuk
  /// keperluan tampilan/pencarian — bukan sebagai key RTDB.
  static String slugifyShopName(String input) {
    final slug = input
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    return slug.isEmpty ? 'toko' : slug;
  }

  /// Legacy helper (dipertahankan bila ada kode lama yang memanggilnya).
  static String normalizeShopId(String input) {
    final upper = input
        .trim()
        .toUpperCase()
        .replaceAll(RegExp(r'[^A-Z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    if (upper.isEmpty) return '';
    return upper.length > 32 ? upper.substring(0, 32) : upper;
  }

  static bool isValidShopId(String shopId) {
    return RegExp(r'^[A-Z0-9][A-Z0-9_]{2,31}$').hasMatch(shopId.trim());
  }

  static bool isValidEmail(String email) {
    final trimmed = email.trim();
    return trimmed.contains('@') && trimmed.contains('.');
  }

  static bool isValidPhone(String phone) {
    final digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
    return digits.length >= 9 && digits.length <= 15;
  }
}
