
class SellerProduct {
  final String id;
  final String name;
  final String category;
  final int price; // dalam IDR
  final int stock;
  final int sold;
  final bool isActive;
  final String? imageUrl;

  const SellerProduct({
    required this.id,
    required this.name,
    required this.category,
    required this.price,
    required this.stock,
    required this.sold,
    this.isActive = true,
    this.imageUrl,
  });
}

class SellerNotificationItem {
  final String id;
  final String title;
  final String subtitle;
  final String timeAgo;
  final bool isUnread;

  const SellerNotificationItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.timeAgo,
    this.isUnread = true,
  });
}

class HomeData {
  static const String storeName = 'Seller Sphere Official';
  static const String storeHandle = '@sellersphere.id';
  static const String storeTier = 'Verified Seller';

  static const int todayRevenue = 4850000;
  static const int pendingOrders = 14;
  static const int lowStockCount = 3;
  static const double storeRating = 4.9;

  static const List<String> categories = [
    'Semua',
    'Elektronik',
    'Peralatan',
    'Aksesoris',
    'Jasa & Modul',
  ];

  static const List<SellerProduct> initialProducts = [
    SellerProduct(
      id: 'PRD-001',
      name: 'ESP32 DevKit V1 + Sensor Kit',
      category: 'Jasa & Modul',
      price: 115000,
      stock: 28,
      sold: 142,
      isActive: true,
    ),
    SellerProduct(
      id: 'PRD-002',
      name: 'Step-Down Buck Converter 12V-5V',
      category: 'Elektronik',
      price: 38000,
      stock: 4,
      sold: 310,
      isActive: true,
    ),
    SellerProduct(
      id: 'PRD-003',
      name: 'Kabel Shielded Outdoor Cat6 (10m)',
      category: 'Aksesoris',
      price: 95000,
      stock: 0,
      sold: 67,
      isActive: false,
    ),
    SellerProduct(
      id: 'PRD-004',
      name: 'Relay Module 4-Channel Optocoupler',
      category: 'Peralatan',
      price: 54000,
      stock: 2,
      sold: 204,
      isActive: true,
    ),
  ];

  static const List<SellerNotificationItem> notifications = [
    SellerNotificationItem(
      id: 'N-1',
      title: 'Pesanan Baru #INV-9021',
      subtitle: '2x ESP32 DevKit V1 menunggu konfirmasi kirim.',
      timeAgo: '5 mnt lalu',
      isUnread: true,
    ),
    SellerNotificationItem(
      id: 'N-2',
      title: 'Stok Hampir Habis',
      subtitle: 'Relay Module 4-Channel tersisa 2 unit.',
      timeAgo: '38 mnt lalu',
      isUnread: true,
    ),
    SellerNotificationItem(
      id: 'N-3',
      title: 'Pencairan Dana Berhasil',
      subtitle: 'Saldo Rp3.200.000 telah diteruskan ke rekening.',
      timeAgo: 'Kemarin',
      isUnread: false,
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
