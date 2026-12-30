/// Filter daftar siaran langsung seller pada tab Live Shop Sphere.
enum LiveFilter { all, liveOnly, scheduled }

/// Model item siaran langsung seller yang dibaca dari RTDB `live_streams`.
class SellerLiveStreamItem {
  const SellerLiveStreamItem({
    required this.id,
    required this.shopId,
    required this.shopName,
    required this.title,
    this.category = 'Live Commerce',
    this.streamUrl,
    this.thumbnailUrl,
    this.isLive = false,
    this.viewerCount = 0,
    this.startedAt,
  });

  final String id;
  final String shopId;
  final String shopName;
  final String title;
  final String category;
  final String? streamUrl;
  final String? thumbnailUrl;
  final bool isLive;
  final int viewerCount;
  final String? startedAt;

  factory SellerLiveStreamItem.fromMap(Map<dynamic, dynamic> map, String key) {
    int parseInt(Object? raw) {
      if (raw is int) return raw;
      if (raw is num) return raw.toInt();
      return int.tryParse('$raw') ?? 0;
    }

    String readStr(Object? raw, [String fallback = '']) {
      final text = raw?.toString().trim() ?? '';
      return text.isEmpty ? fallback : text;
    }

    final status = readStr(map['status']).toLowerCase();
    final isLive =
        map['isLive'] == true ||
        map['isOnline'] == true ||
        status == 'live' ||
        status == 'online';

    final streamUrl = readStr(map['streamUrl'] ?? map['playbackUrl']);
    final thumbnailUrl = readStr(map['thumbnailUrl'] ?? map['bannerUrl']);
    final startedAt = readStr(map['startedAt']);

    return SellerLiveStreamItem(
      id: key,
      shopId: readStr(map['shopId']),
      shopName: readStr(map['shopName'] ?? map['sellerName'], 'Toko Seller'),
      title: readStr(map['title'], 'Siaran Langsung Seller'),
      category: readStr(map['category'], 'Live Commerce'),
      streamUrl: streamUrl.isEmpty ? null : streamUrl,
      thumbnailUrl: thumbnailUrl.isEmpty ? null : thumbnailUrl,
      isLive: isLive,
      viewerCount: parseInt(map['viewerCount'] ?? map['viewers']),
      startedAt: startedAt.isEmpty ? null : startedAt,
    );
  }
}

/// Label tampilan untuk setiap opsi filter live streaming.
extension LiveFilterLabel on LiveFilter {
  String get label => switch (this) {
    LiveFilter.all => 'Semua',
    LiveFilter.liveOnly => 'Sedang Live',
    LiveFilter.scheduled => 'Terjadwal',
  };
}
