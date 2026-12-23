import 'package:flutter/material.dart';

enum SummaryPeriod { today, month, compare }

enum SummaryTier { platinum, gold, rising }

@immutable
class SellerPerformanceRecord {
  final String sellerId;
  final String storeName;
  final String sellerName;
  final SummaryTier tier;
  final double rating;
  final double satisfactionPct;
  final int sellerSphereActiveDays30d;
  final int activePromosCount;
  final int ordersCompleted;
  final double revenueIdr;
  final double networkUptimePct; // dari Admin Mikrotik
  final double avgReplyMinutes; // dari Client Connect
  final String highlightNote;

  const SellerPerformanceRecord({
    required this.sellerId,
    required this.storeName,
    required this.sellerName,
    required this.tier,
    required this.rating,
    required this.satisfactionPct,
    required this.sellerSphereActiveDays30d,
    required this.activePromosCount,
    required this.ordersCompleted,
    required this.revenueIdr,
    required this.networkUptimePct,
    required this.avgReplyMinutes,
    required this.highlightNote,
  });

  /// Skor komposit 0–100 untuk rekomendasi alami lintas aplikasi.
  int get compositeScore {
    final ratingScore = ((rating / 5.0) * 25).round();
    final satisfactionScore = ((satisfactionPct / 100.0) * 25).round();
    final activityScore =
        ((sellerSphereActiveDays30d / 30.0) * 20).clamp(0, 20).round();
    final promoScore = (activePromosCount * 4).clamp(0, 15);
    final infraScore = ((networkUptimePct / 100.0) * 15).round();
    return (ratingScore +
            satisfactionScore +
            activityScore +
            promoScore +
            infraScore)
        .clamp(0, 100);
  }

  SellerPerformanceRecord copyWith({
    String? sellerId,
    String? storeName,
    String? sellerName,
    SummaryTier? tier,
    double? rating,
    double? satisfactionPct,
    int? sellerSphereActiveDays30d,
    int? activePromosCount,
    int? ordersCompleted,
    double? revenueIdr,
    double? networkUptimePct,
    double? avgReplyMinutes,
    String? highlightNote,
  }) {
    return SellerPerformanceRecord(
      sellerId: sellerId ?? this.sellerId,
      storeName: storeName ?? this.storeName,
      sellerName: sellerName ?? this.sellerName,
      tier: tier ?? this.tier,
      rating: rating ?? this.rating,
      satisfactionPct: satisfactionPct ?? this.satisfactionPct,
      sellerSphereActiveDays30d:
          sellerSphereActiveDays30d ?? this.sellerSphereActiveDays30d,
      activePromosCount: activePromosCount ?? this.activePromosCount,
      ordersCompleted: ordersCompleted ?? this.ordersCompleted,
      revenueIdr: revenueIdr ?? this.revenueIdr,
      networkUptimePct: networkUptimePct ?? this.networkUptimePct,
      avgReplyMinutes: avgReplyMinutes ?? this.avgReplyMinutes,
      highlightNote: highlightNote ?? this.highlightNote,
    );
  }
}

@immutable
class CrossAppRecommendation {
  final String id;
  final String sourceApp; // Shop Sphere, Admin Mikrotik, Client Connect
  final String title;
  final String detail;
  final String impactLabel;

  const CrossAppRecommendation({
    required this.id,
    required this.sourceApp,
    required this.title,
    required this.detail,
    required this.impactLabel,
  });
}

abstract final class SummarySeed {
  static List<SellerPerformanceRecord> topSellers() {
    return const [
      SellerPerformanceRecord(
        sellerId: 'SLR-011',
        storeName: 'Dapur Nusantara Official',
        sellerName: 'Nadia Putri',
        tier: SummaryTier.platinum,
        rating: 4.9,
        satisfactionPct: 98.4,
        sellerSphereActiveDays30d: 30,
        activePromosCount: 4,
        ordersCompleted: 642,
        revenueIdr: 48600000,
        networkUptimePct: 99.9,
        avgReplyMinutes: 6.5,
        highlightNote:
            'Konsisten live batch harian + bundling gratis ongkir dengan repeat order tinggi.',
      ),
      SellerPerformanceRecord(
        sellerId: 'SLR-027',
        storeName: 'Rumahonline Supply',
        sellerName: 'Raka Pratama',
        tier: SummaryTier.platinum,
        rating: 4.9,
        satisfactionPct: 97.1,
        sellerSphereActiveDays30d: 29,
        activePromosCount: 3,
        ordersCompleted: 518,
        revenueIdr: 39250000,
        networkUptimePct: 99.8,
        avgReplyMinutes: 8.0,
        highlightNote:
            'Pengemasan rapi & promo flash sale terjadwal tanpa kendala antrean.',
      ),
      SellerPerformanceRecord(
        sellerId: 'SLR-043',
        storeName: 'Cianjur Craft & Goods',
        sellerName: 'Siti Aminah',
        tier: SummaryTier.gold,
        rating: 4.8,
        satisfactionPct: 95.6,
        sellerSphereActiveDays30d: 26,
        activePromosCount: 2,
        ordersCompleted: 284,
        revenueIdr: 19800000,
        networkUptimePct: 99.2,
        avgReplyMinutes: 11.2,
        highlightNote:
            'Voucher pembeli baru efektif menaikkan konversi katalog akhir pekan.',
      ),
    ];
  }

  static List<CrossAppRecommendation> recommendations() {
    return const [
      CrossAppRecommendation(
        id: 'REC-1',
        sourceApp: 'Shop Sphere',
        title: 'Sorot Paket Bundling di Beranda Promo',
        detail:
            'Seller dengan rating >= 4.8 dan 2+ promo aktif mencatat konversi keranjang 1.4x lebih tinggi.',
        impactLabel: '+24% klik produk',
      ),
      CrossAppRecommendation(
        id: 'REC-2',
        sourceApp: 'Admin Mikrotik',
        title: 'Prioritas Bandwidth Saat Jadwal Live',
        detail:
            'Booth seller dengan uptime >= 99.5% layak mendapat slot prioritas antrean saat puncak promo.',
        impactLabel: '0 drop stream',
      ),
      CrossAppRecommendation(
        id: 'REC-3',
        sourceApp: 'Client Connect',
        title: 'Template Badge "Fast Response"',
        detail:
            'Balasan rata-rata < 10 menit meningkatkan kepuasan pasca-terima dan ulasan bintang 5.',
        impactLabel: '97%+ CSAT',
      ),
    ];
  }
}
