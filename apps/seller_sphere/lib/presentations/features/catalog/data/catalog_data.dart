import 'package:flutter/material.dart';

enum CatalogStockFilter { all, active, lowStock, outOfStock, draft }

enum CatalogSortBy { newest, priceAsc, priceDesc, stockAsc, bestSeller }

@immutable
class CatalogItem {
  final String id;
  final String sku;
  final String name;
  final String category;
  final int price; // IDR
  final int stock;
  final int sold;
  final bool isActive;
  final bool isDraft;
  final String? imageUrl;

  const CatalogItem({
    required this.id,
    required this.sku,
    required this.name,
    required this.category,
    required this.price,
    required this.stock,
    required this.sold,
    this.isActive = true,
    this.isDraft = false,
    this.imageUrl,
  });

  CatalogItem copyWith({
    String? id,
    String? sku,
    String? name,
    String? category,
    int? price,
    int? stock,
    int? sold,
    bool? isActive,
    bool? isDraft,
    String? imageUrl,
  }) {
    return CatalogItem(
      id: id ?? this.id,
      sku: sku ?? this.sku,
      name: name ?? this.name,
      category: category ?? this.category,
      price: price ?? this.price,
      stock: stock ?? this.stock,
      sold: sold ?? this.sold,
      isActive: isActive ?? this.isActive,
      isDraft: isDraft ?? this.isDraft,
      imageUrl: imageUrl ?? this.imageUrl,
    );
  }
}

class CatalogData {
  static const String storeName = 'Seller Sphere Official';
  static const String storeHandle = '@sellersphere.id';
  static const String storeTier = 'Verified Seller';

  static const List<String> categories = [
    'Semua',
    'Elektronik',
    'Peralatan',
    'Aksesoris',
    'Jasa & Modul',
  ];

  static const List<CatalogItem> initialItems = [
    CatalogItem(
      id: 'CAT-001',
      sku: 'SKU-ESP32-V1',
      name: 'ESP32 DevKit V1 + Sensor Kit',
      category: 'Jasa & Modul',
      price: 115000,
      stock: 28,
      sold: 142,
      isActive: true,
    ),
    CatalogItem(
      id: 'CAT-002',
      sku: 'SKU-BUCK-12V5V',
      name: 'Step-Down Buck Converter 12V-5V',
      category: 'Elektronik',
      price: 38000,
      stock: 4,
      sold: 310,
      isActive: true,
    ),
    CatalogItem(
      id: 'CAT-003',
      sku: 'SKU-LAN-CAT6-SH',
      name: 'Kabel Shielded Outdoor Cat6 (10m)',
      category: 'Aksesoris',
      price: 95000,
      stock: 0,
      sold: 67,
      isActive: false,
    ),
    CatalogItem(
      id: 'CAT-004',
      sku: 'SKU-RLY-4CH',
      name: 'Relay Module 4-Channel Optocoupler',
      category: 'Peralatan',
      price: 54000,
      stock: 2,
      sold: 204,
      isActive: true,
    ),
    CatalogItem(
      id: 'CAT-005',
      sku: 'SKU-RS485-USB',
      name: 'RS485 to TTL Converter Industrial',
      category: 'Elektronik',
      price: 46000,
      stock: 15,
      sold: 19,
      isActive: false,
      isDraft: true,
    ),
  ];

  static String formatIdr(int amount) {
    final s = amount.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buffer.write('.');
      buffer.write(s[i]);
    }
    return 'Rp${buffer.toString()}';
  }
}
