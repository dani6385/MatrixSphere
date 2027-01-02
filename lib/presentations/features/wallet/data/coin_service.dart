import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_core/shared_core.dart';

/// Konfigurasi aturan perhitungan koin tayangan iklan internal Shop Sphere.
/// Siap disambungkan ke callback `onUserEarnedReward` Google AdMob nanti.
class CoinConfig {
  CoinConfig._();

  static const int coinsPerAd = 10;
  static const int maxAdsPerDay = 10;
  static const int watchDurationSeconds = 5;

  static int get maxCoinsPerDay => coinsPerAd * maxAdsPerDay;
}

@immutable
class PromoAdItem {
  final String id;
  final String title;
  final String subtitle;
  final String advertiser;
  final String? bannerUrl;
  final String source;

  const PromoAdItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.advertiser,
    this.bannerUrl,
    this.source = 'internal_promo',
  });

  factory PromoAdItem.fromMap(String id, Map<String, dynamic> map) {
    return PromoAdItem(
      id: id,
      title: SafeParse.asString(map['title'], fallback: 'Promo Spesial'),
      subtitle: SafeParse.asString(
        map['subtitle'] ?? map['description'],
        fallback: 'Tonton tayangan promo ini untuk mendapatkan +10 koin.',
      ),
      advertiser: SafeParse.asString(
        map['advertiser'] ?? map['shopName'],
        fallback: 'Matrix Sphere',
      ),
      bannerUrl: SafeParse.asString(map['bannerUrl'] ?? map['imageUrl']).isNotEmpty
          ? SafeParse.asString(map['bannerUrl'] ?? map['imageUrl'])
          : null,
      source: SafeParse.asString(map['source'], fallback: 'internal_promo'),
    );
  }
}

@immutable
class CoinHistoryItem {
  final String id;
  final String adId;
  final String adTitle;
  final int coins;
  final String dateKey;
  final String source;
  final int createdAtMs;

  const CoinHistoryItem({
    required this.id,
    required this.adId,
    required this.adTitle,
    required this.coins,
    required this.dateKey,
    required this.source,
    required this.createdAtMs,
  });

  factory CoinHistoryItem.fromMap(String id, Map<String, dynamic> map) {
    return CoinHistoryItem(
      id: id,
      adId: SafeParse.asString(map['adId']),
      adTitle: SafeParse.asString(
        map['adTitle'] ?? map['title'],
        fallback: 'Tayangan Iklan Promo',
      ),
      coins: SafeParse.asInt(map['coins'], fallback: CoinConfig.coinsPerAd),
      dateKey: SafeParse.asString(map['dateKey']),
      source: SafeParse.asString(map['source'], fallback: 'internal_promo'),
      createdAtMs: SafeParse.asTimestampMs(map['createdAt']) ?? 0,
    );
  }
}

@immutable
class UserCoinSnapshot {
  final int balance;
  final int todayCount;
  final List<CoinHistoryItem> history;

  const UserCoinSnapshot({
    this.balance = 0,
    this.todayCount = 0,
    this.history = const <CoinHistoryItem>[],
  });

  int get remainingToday =>
      (CoinConfig.maxAdsPerDay - todayCount).clamp(0, CoinConfig.maxAdsPerDay);
  bool get canWatchMoreToday => todayCount < CoinConfig.maxAdsPerDay;
}

class CoinService {
  CoinService._();

  static final FirebaseDatabase _db = FirebaseDatabase.instance;

  static const List<PromoAdItem> fallbackAds = <PromoAdItem>[
    PromoAdItem(
      id: 'promo_shop_sphere',
      title: 'Belanja Hemat di Shop Sphere',
      subtitle: 'Temukan toko terdekat dengan harga terbaik setiap hari.',
      advertiser: 'Shop Sphere',
    ),
    PromoAdItem(
      id: 'promo_seller_sphere',
      title: 'Buka Toko Gratis di Seller Sphere',
      subtitle: 'Kelola stok, pesanan, dan live streaming dari satu aplikasi.',
      advertiser: 'Seller Sphere',
    ),
    PromoAdItem(
      id: 'promo_voucher_wifi',
      title: 'Paket Voucher WiFi Cepat',
      subtitle: 'Koneksi stabil untuk rumah dan usaha lewat mitra resmi kami.',
      advertiser: 'Client Connectivity',
    ),
    PromoAdItem(
      id: 'promo_matrix_wallet',
      title: 'Top Up Saldo Mudah & Aman',
      subtitle: 'Transfer bank diverifikasi tim Keuangan Matrix Sphere.',
      advertiser: 'Matrix Sphere',
    ),
  ];

  static String todayDateKey([DateTime? now]) {
    final dt = (now ?? DateTime.now()).toLocal();
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '${dt.year}-$m-$d';
  }

  /// Stream real-time saldo koin milik [uid].
  static Stream<int> watchBalance(String uid) {
    final cleanUid = uid.trim();
    if (cleanUid.isEmpty) return Stream<int>.value(0);
    return _db
        .ref('user_coins/$cleanUid/balance')
        .onValue
        .map((event) => SafeParse.asInt(event.snapshot.value));
  }

  /// Membaca saldo koin, jumlah tayangan hari ini, dan riwayat perolehan.
  static Future<UserCoinSnapshot> loadSnapshot(String uid) async {
    final cleanUid = uid.trim();
    if (cleanUid.isEmpty) return const UserCoinSnapshot();

    final snapshot = await _db.ref('user_coins/$cleanUid').get();
    final root = SafeParse.asStringMap(snapshot.value);
    if (root.isEmpty) return const UserCoinSnapshot();

    final dateKey = todayDateKey();
    final dailyRoot = SafeParse.asStringMap(root['daily']);
    final todayMap = SafeParse.asStringMap(dailyRoot[dateKey]);
    final historyRaw = SafeParse.asStringMap(root['history']);

    final history = <CoinHistoryItem>[];
    historyRaw.forEach((key, value) {
      final map = SafeParse.asStringMap(value);
      if (map.isNotEmpty) {
        history.add(CoinHistoryItem.fromMap(key, map));
      }
    });
    history.sort((a, b) => b.createdAtMs.compareTo(a.createdAtMs));

    return UserCoinSnapshot(
      balance: SafeParse.asInt(root['balance']),
      todayCount: SafeParse.asInt(todayMap['count']),
      history: history,
    );
  }

  /// Membaca daftar iklan promo aktif dari RTDB (`ads_promos`),
  /// dengan fallback bawaan bila node masih kosong.
  static Future<List<PromoAdItem>> loadPromoAds() async {
    try {
      final snap = await _db.ref('ads_promos').get();
      final root = SafeParse.asStringMap(snap.value);
      final items = <PromoAdItem>[];
      root.forEach((key, value) {
        final map = SafeParse.asStringMap(value);
        if (map.isEmpty || map['active'] == false) return;
        items.add(PromoAdItem.fromMap(key, map));
      });
      if (items.isNotEmpty) return items;
    } catch (_) {
      // Gunakan promo bawaan bila node belum tersedia.
    }
    return fallbackAds;
  }

  /// Mencatat tayangan iklan selesai dan menambahkan **+10 koin** secara atomik.
  /// Melempar `StateError` jika batas 10 tayangan/hari sudah tercapai.
  static Future<UserCoinSnapshot> claimAdReward({
    required String uid,
    required PromoAdItem ad,
  }) async {
    final cleanUid = uid.trim();
    if (cleanUid.isEmpty) {
      throw StateError('Silakan login terlebih dahulu untuk klaim koin.');
    }

    final current = await loadSnapshot(cleanUid);
    if (!current.canWatchMoreToday) {
      throw StateError(
        'Batas harian tercapai (${CoinConfig.maxAdsPerDay} tayangan / hari). '
        'Coba lagi besok!',
      );
    }

    final dateKey = todayDateKey();
    final entryRef = _db.ref('user_coins/$cleanUid/history').push();
    final entryId = entryRef.key ?? 'ad_${DateTime.now().millisecondsSinceEpoch}';

    await _db.ref('user_coins/$cleanUid').update(<String, Object?>{
      'balance': ServerValue.increment(CoinConfig.coinsPerAd),
      'daily/$dateKey/count': ServerValue.increment(1),
      'history/$entryId': <String, Object?>{
        'adId': ad.id,
        'adTitle': ad.title,
        'coins': CoinConfig.coinsPerAd,
        'dateKey': dateKey,
        'source': ad.source,
        'createdAt': ServerValue.timestamp,
      },
    });

    return loadSnapshot(cleanUid);
  }
}
