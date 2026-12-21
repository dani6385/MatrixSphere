// D:/matrixsphere/apps/client_connectivity/lib/features/home/widgets/home_body.dart
import 'package:flutter/material.dart';

class MikrotikOffer {
  final String id;
  final String title;
  final String quotaLabel;
  final String speedLabel;
  final String validityLabel;
  final String priceLabel;
  final String badge;
  final bool isRecommended;

  const MikrotikOffer({
    required this.id,
    required this.title,
    required this.quotaLabel,
    required this.speedLabel,
    required this.validityLabel,
    required this.priceLabel,
    required this.badge,
    this.isRecommended = false,
  });
}

class HomeBody extends StatelessWidget {
  const HomeBody({super.key});

  // Data hardcode sesi Wi-Fi MikroTik saat ini
  static const String _clientIp = '192.168.88.142';
  static const String _macAddress = 'D8:3A:DD:4B:19:A2';
  static const String _activePlan = 'Paket Harian 15 GB';
  static const Duration _uptime = Duration(hours: 4, minutes: 38, seconds: 12);
  static const double _usedQuotaGb = 9.4;
  static const double _totalQuotaGb = 15.0;
  static const String _uploadLabel = '1.8 GB';
  static const String _downloadLabel = '7.6 GB';
  static const String _rateLimitLabel = 'Up 10M / Down 25M';

  // Data hardcode penawaran dari Admin MikroTik
  static const List<MikrotikOffer> _offers = [
    MikrotikOffer(
      id: 'offer_daily_15',
      title: 'Voucher Harian Lancar',
      quotaLabel: '15 GB',
      speedLabel: 'Up to 25 Mbps',
      validityLabel: 'Aktif 24 Jam',
      priceLabel: 'Rp 10.000',
      badge: 'POPULER',
      isRecommended: true,
    ),
    MikrotikOffer(
      id: 'offer_weekly_60',
      title: 'Paket Mingguan Kerja',
      quotaLabel: '60 GB',
      speedLabel: 'Up to 35 Mbps',
      validityLabel: 'Aktif 7 Hari',
      priceLabel: 'Rp 35.000',
      badge: 'HEMAT',
    ),
    MikrotikOffer(
      id: 'offer_boost_5',
      title: 'Top-Up Kuota Tambahan',
      quotaLabel: '5 GB',
      speedLabel: 'Burst 50 Mbps',
      validityLabel: 'Ikut Masa Aktif',
      priceLabel: 'Rp 5.000',
      badge: 'BOOSTER',
    ),
  ];

  double _bottomNavPadding(BuildContext context) {
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    return bottomInset + 96.0;
  }

  String _formatDuration(Duration d) {
    final h = d.inHours.toString().padLeft(2, '0');
    final m = (d.inMinutes % 60).toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final progress = (_usedQuotaGb / _totalQuotaGb).clamp(0.0, 1.0);
    final remainingGb = (_totalQuotaGb - _usedQuotaGb).clamp(
      0.0,
      _totalQuotaGb,
    );

    return ListView(
      padding: EdgeInsets.fromLTRB(12, 12, 12, _bottomNavPadding(context)),
      children: [
        _SessionHeroCard(
          activePlan: _activePlan,
          uptimeText: _formatDuration(_uptime),
          rateLimitText: _rateLimitLabel,
          ipAddress: _clientIp,
          macAddress: _macAddress,
        ),
        const SizedBox(height: 14),
        _QuotaCard(
          usedGb: _usedQuotaGb,
          totalGb: _totalQuotaGb,
          remainingGb: remainingGb,
          progress: progress,
          uploadLabel: _uploadLabel,
          downloadLabel: _downloadLabel,
        ),
        const SizedBox(height: 20),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Penawaran Admin MikroTik',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              '${_offers.length} paket',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ..._offers.map(
          (offer) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _OfferCard(
              offer: offer,
              onSelect: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Dipilih: ${offer.title} (${offer.priceLabel}) — mode preview.',
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _SessionHeroCard extends StatelessWidget {
  final String activePlan;
  final String uptimeText;
  final String rateLimitText;
  final String ipAddress;
  final String macAddress;

  const _SessionHeroCard({
    required this.activePlan,
    required this.uptimeText,
    required this.rateLimitText,
    required this.ipAddress,
    required this.macAddress,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      elevation: 0,
      color: colorScheme.primaryContainer.withValues(alpha: 0.45),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.timer_outlined, size: 20),
                const SizedBox(width: 8),
                Text(
                  'Waktu Pemakaian Wi-Fi',
                  style: Theme.of(
                    context,
                  ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
                const Spacer(),
                Chip(
                  label: Text(activePlan),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              uptimeText,
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Limit: $rateLimitText',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const Divider(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'IP: $ipAddress',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                Text(
                  'MAC: $macAddress',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _QuotaCard extends StatelessWidget {
  final double usedGb;
  final double totalGb;
  final double remainingGb;
  final double progress;
  final String uploadLabel;
  final String downloadLabel;

  const _QuotaCard({
    required this.usedGb,
    required this.totalGb,
    required this.remainingGb,
    required this.progress,
    required this.uploadLabel,
    required this.downloadLabel,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Batas Kuota MikroTik',
                  style: Theme.of(
                    context,
                  ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
                Text(
                  'Sisa ${remainingGb.toStringAsFixed(1)} GB',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(value: progress, minHeight: 10),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Terpakai: ${usedGb.toStringAsFixed(1)} GB'),
                Text('Batas: ${totalGb.toStringAsFixed(1)} GB'),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _TrafficPill(
                    icon: Icons.arrow_downward,
                    label: 'Download',
                    value: downloadLabel,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _TrafficPill(
                    icon: Icons.arrow_upward,
                    label: 'Upload',
                    value: uploadLabel,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TrafficPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _TrafficPill({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: Theme.of(context).textTheme.labelSmall),
              Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
            ],
          ),
        ],
      ),
    );
  }
}

class _OfferCard extends StatelessWidget {
  final MikrotikOffer offer;
  final VoidCallback onSelect;

  const _OfferCard({required this.offer, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: offer.isRecommended
              ? colorScheme.primary
              : colorScheme.outlineVariant,
          width: offer.isRecommended ? 1.5 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        offer.title,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: colorScheme.secondaryContainer,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          offer.badge,
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${offer.quotaLabel} • ${offer.speedLabel} • ${offer.validityLabel}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  offer.priceLabel,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                FilledButton.tonal(
                  onPressed: onSelect,
                  style: FilledButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                  child: const Text('Ambil'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
