import 'package:flutter/material.dart';

enum StockStatusFilter { all, healthy, lowStock, outOfStock, overstock }

enum StockSortBy { lowestStock, highestStock, skuAsc, recentlyUpdated }

enum StockChangeReason { restock, sold, adjustment, damaged, returned }

@immutable
class StockProductItem {
  final String id;
  final String sku;
  final String name;
  final String category;
  final String rackLocation;
  final int availableStock;
  final int reservedStock;
  final int minThreshold;
  final int maxThreshold;
  final DateTime lastUpdated;

  const StockProductItem({
    required this.id,
    required this.sku,
    required this.name,
    required this.category,
    required this.rackLocation,
    required this.availableStock,
    this.reservedStock = 0,
    this.minThreshold = 5,
    this.maxThreshold = 100,
    required this.lastUpdated,
  });

  int get totalStock => availableStock + reservedStock;
  bool get isOutOfStock => availableStock == 0;
  bool get isLowStock => availableStock > 0 && availableStock <= minThreshold;
  bool get isOverstock => availableStock > maxThreshold;

  StockProductItem copyWith({
    String? id,
    String? sku,
    String? name,
    String? category,
    String? rackLocation,
    int? availableStock,
    int? reservedStock,
    int? minThreshold,
    int? maxThreshold,
    DateTime? lastUpdated,
  }) {
    return StockProductItem(
      id: id ?? this.id,
      sku: sku ?? this.sku,
      name: name ?? this.name,
      category: category ?? this.category,
      rackLocation: rackLocation ?? this.rackLocation,
      availableStock: availableStock ?? this.availableStock,
      reservedStock: reservedStock ?? this.reservedStock,
      minThreshold: minThreshold ?? this.minThreshold,
      maxThreshold: maxThreshold ?? this.maxThreshold,
      lastUpdated: lastUpdated ?? this.lastUpdated,
    );
  }
}

@immutable
class StockMovementLog {
  final String id;
  final String sku;
  final String productName;
  final int delta;
  final int afterStock;
  final StockChangeReason reason;
  final DateTime timestamp;
  final String? note;

  const StockMovementLog({
    required this.id,
    required this.sku,
    required this.productName,
    required this.delta,
    required this.afterStock,
    required this.reason,
    required this.timestamp,
    this.note,
  });
}

class StockData {
  static const String storeName = 'Seller Sphere Official';
  static const String storeHandle = '@sellersphere.id';

  static const List<String> categories = [
    'Semua',
    'Elektronik',
    'Peralatan',
    'Aksesoris',
    'Jasa & Modul',
  ];

  static final List<StockProductItem> initialItems = [
    StockProductItem(
      id: 'STK-001',
      sku: 'SKU-ESP32-V1',
      name: 'ESP32 DevKit V1 + Sensor Kit',
      category: 'Jasa & Modul',
      rackLocation: 'Rak A-01',
      availableStock: 28,
      reservedStock: 4,
      minThreshold: 8,
      maxThreshold: 80,
      lastUpdated: DateTime(2026, 12, 24, 9, 15),
    ),
    StockProductItem(
      id: 'STK-002',
      sku: 'SKU-BUCK-12V5V',
      name: 'Step-Down Buck Converter 12V-5V',
      category: 'Elektronik',
      rackLocation: 'Rak A-03',
      availableStock: 4,
      reservedStock: 2,
      minThreshold: 10,
      maxThreshold: 100,
      lastUpdated: DateTime(2026, 12, 24, 10, 40),
    ),
    StockProductItem(
      id: 'STK-003',
      sku: 'SKU-LAN-CAT6-SH',
      name: 'Kabel Shielded Outdoor Cat6 (10m)',
      category: 'Aksesoris',
      rackLocation: 'Rak B-02',
      availableStock: 0,
      reservedStock: 0,
      minThreshold: 5,
      maxThreshold: 50,
      lastUpdated: DateTime(2026, 12, 23, 16, 20),
    ),
    StockProductItem(
      id: 'STK-004',
      sku: 'SKU-RLY-4CH',
      name: 'Relay Module 4-Channel Optocoupler',
      category: 'Peralatan',
      rackLocation: 'Rak C-01',
      availableStock: 2,
      reservedStock: 1,
      minThreshold: 6,
      maxThreshold: 60,
      lastUpdated: DateTime(2026, 12, 24, 11, 5),
    ),
    StockProductItem(
      id: 'STK-005',
      sku: 'SKU-RS485-USB',
      name: 'RS485 to TTL Converter Industrial',
      category: 'Elektronik',
      rackLocation: 'Rak A-05',
      availableStock: 120,
      reservedStock: 5,
      minThreshold: 10,
      maxThreshold: 100,
      lastUpdated: DateTime(2026, 12, 22, 14, 10),
    ),
  ];

  static final List<StockMovementLog> initialLogs = [
    StockMovementLog(
      id: 'LOG-1',
      sku: 'SKU-ESP32-V1',
      productName: 'ESP32 DevKit V1 + Sensor Kit',
      delta: 15,
      afterStock: 28,
      reason: StockChangeReason.restock,
      timestamp: DateTime(2026, 12, 24, 9, 15),
      note: 'Barang masuk dari supplier',
    ),
    StockMovementLog(
      id: 'LOG-2',
      sku: 'SKU-RLY-4CH',
      productName: 'Relay Module 4-Channel Optocoupler',
      delta: -3,
      afterStock: 2,
      reason: StockChangeReason.sold,
      timestamp: DateTime(2026, 12, 24, 11, 5),
      note: 'Pesanan #INV-9021',
    ),
  ];

  static String reasonLabel(StockChangeReason reason) {
    switch (reason) {
      case StockChangeReason.restock:
        return 'Restock';
      case StockChangeReason.sold:
        return 'Terjual';
      case StockChangeReason.adjustment:
        return 'Opname';
      case StockChangeReason.damaged:
        return 'Rusak';
      case StockChangeReason.returned:
        return 'Retur';
    }
  }
}
