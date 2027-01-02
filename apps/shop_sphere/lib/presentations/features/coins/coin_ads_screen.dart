import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:matrix_sphere/presentations/features/wallet/data/coin_service.dart';
import 'package:shared_core/shared_core.dart';
import 'package:shared_services/shared_services.dart';
import 'package:shared_ui/shared_ui.dart';

/// Halaman Koin & Tayangan Iklan Promo internal Shop Sphere:
/// - **10 koin per tayangan**
/// - **Batas 10 tayangan / hari per akun** (maks. 100 koin/hari)
/// - Siap disambungkan ke callback `onUserEarnedReward` Google AdMob nanti.
class CoinAdsScreen extends StatefulWidget {
  const CoinAdsScreen({super.key});

  @override
  State<CoinAdsScreen> createState() => _CoinAdsScreenState();
}

class _CoinAdsScreenState extends State<CoinAdsScreen> {
  UserCoinSnapshot _snapshot = const UserCoinSnapshot();
  List<PromoAdItem> _ads = CoinService.fallbackAds;
  bool _isLoading = true;
  bool _isClaiming = false;
  String? _errorMessage;

  String get _uid => FirebaseAuth.instance.currentUser?.uid.trim() ?? '';

  @override
  void initState() {
    super.initState();
    unawaited(_loadAll());
  }

  Future<void> _loadAll() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final results = await Future.wait<Object>([
        CoinService.loadPromoAds(),
        _uid.isNotEmpty
            ? CoinService.loadSnapshot(_uid)
            : Future.value(const UserCoinSnapshot()),
      ]);
      if (!mounted) return;
      setState(() {
        _ads = results[0] as List<PromoAdItem>;
        _snapshot = results[1] as UserCoinSnapshot;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = FirebaseErrorMapper.toMessage(
          e,
          fallback: 'Gagal memuat data koin & iklan.',
        );
      });
    }
  }

  Future<void> _watchAdAndClaim(PromoAdItem ad) async {
    if (_isClaiming) return;
    if (_uid.isEmpty) {
      showCenterSnackBar(
        context,
        'Silakan login terlebih dahulu untuk mendapatkan koin.',
        isError: true,
      );
      return;
    }
    if (!_snapshot.canWatchMoreToday) {
      showCenterSnackBar(
        context,
        'Batas ${CoinConfig.maxAdsPerDay} tayangan hari ini sudah tercapai.',
        isError: true,
      );
      return;
    }

    final completed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _PromoAdCountdownDialog(ad: ad),
    );
    if (completed != true || !mounted) return;

    setState(() => _isClaiming = true);
    try {
      final updated = await CoinService.claimAdReward(uid: _uid, ad: ad);
      if (!mounted) return;
      setState(() {
        _snapshot = updated;
        _isClaiming = false;
      });
      showCenterSnackBar(
        context,
        '+${CoinConfig.coinsPerAd} Koin berhasil ditambahkan!',
        isSuccess: true,
        icon: Icons.monetization_on_rounded,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isClaiming = false);
      showCenterSnackBar(
        context,
        FirebaseErrorMapper.toMessage(
          e,
          fallback: 'Gagal mengklaim koin tayangan iklan.',
        ),
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final progress =
        (_snapshot.todayCount / CoinConfig.maxAdsPerDay).clamp(0.0, 1.0);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Koin & Tayangan Iklan'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: _isLoading ? null : _loadAll,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadAll,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                children: [
                  if (_errorMessage != null)
                    Card(
                      color: scheme.errorContainer,
                      margin: const EdgeInsets.only(bottom: 12),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Text(
                          _errorMessage!,
                          style: TextStyle(color: scheme.onErrorContainer),
                        ),
                      ),
                    ),

                  // Kartu Ringkasan Saldo Koin
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Colors.amber.shade700, Colors.orange.shade600],
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(
                              Icons.monetization_on_rounded,
                              color: Colors.white,
                              size: 24,
                            ),
                            SizedBox(width: 8),
                            Text(
                              'Saldo Koin Saya',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${CurrencyFormatter.formatNumber(_snapshot.balance)} Koin',
                          style: theme.textTheme.headlineMedium?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 12),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            value: progress,
                            minHeight: 8,
                            backgroundColor: Colors.white.withValues(alpha: 0.25),
                            valueColor: const AlwaysStoppedAnimation<Color>(
                              Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Hari ini: ${_snapshot.todayCount} / ${CoinConfig.maxAdsPerDay} tayangan '
                          '(+${CoinConfig.coinsPerAd} koin/tayangan • sisa ${_snapshot.remainingToday})',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.92),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  Text(
                    'Tonton Iklan Promo (+${CoinConfig.coinsPerAd} Koin)',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ..._ads.map((ad) {
                    final disabled = _isClaiming || !_snapshot.canWatchMoreToday;
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: Colors.amber.withValues(alpha: 0.16),
                          child: Icon(
                            Icons.play_circle_fill_rounded,
                            color: Colors.amber.shade800,
                          ),
                        ),
                        title: Text(
                          ad.title,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          '${ad.advertiser} • ${ad.subtitle}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12),
                        ),
                        trailing: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.amber.shade800,
                            foregroundColor: Colors.white,
                            visualDensity: VisualDensity.compact,
                          ),
                          onPressed: disabled
                              ? null
                              : () => unawaited(_watchAdAndClaim(ad)),
                          child: Text(
                            _snapshot.canWatchMoreToday
                                ? '+${CoinConfig.coinsPerAd}'
                                : 'Habis',
                          ),
                        ),
                      ),
                    );
                  }),
                  const SizedBox(height: 18),

                  Text(
                    'Riwayat Perolehan Koin (${_snapshot.history.length})',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (_snapshot.history.isEmpty)
                    Card(
                      elevation: 0,
                      color: scheme.surfaceContainerLow,
                      child: const Padding(
                        padding: EdgeInsets.all(18),
                        child: Text(
                          'Belum ada riwayat koin. Tonton iklan promo di atas '
                          'untuk mulai mengumpulkan koin.',
                        ),
                      ),
                    )
                  else
                    Card(
                      elevation: 0,
                      color: scheme.surfaceContainerLow,
                      child: Column(
                        children: [
                          for (int i = 0; i < _snapshot.history.length; i++) ...[
                            Builder(
                              builder: (_) {
                                final item = _snapshot.history[i];
                                final dt = DateFormatter.fromTimestampMs(
                                  item.createdAtMs,
                                );
                                return ListTile(
                                  dense: true,
                                  leading: Icon(
                                    Icons.monetization_on_outlined,
                                    color: Colors.amber.shade800,
                                  ),
                                  title: Text(
                                    item.adTitle,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  subtitle: Text(
                                    dt != null
                                        ? DateFormatter.formatDateTime(dt)
                                        : item.dateKey,
                                    style: const TextStyle(fontSize: 11),
                                  ),
                                  trailing: Text(
                                    '+${item.coins} Koin',
                                    style: TextStyle(
                                      color: Colors.green.shade700,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                );
                              },
                            ),
                            if (i < _snapshot.history.length - 1)
                              const Divider(height: 1, indent: 56),
                          ],
                        ],
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}

class _PromoAdCountdownDialog extends StatefulWidget {
  final PromoAdItem ad;

  const _PromoAdCountdownDialog({required this.ad});

  @override
  State<_PromoAdCountdownDialog> createState() =>
      _PromoAdCountdownDialogState();
}

class _PromoAdCountdownDialogState extends State<_PromoAdCountdownDialog> {
  int _secondsLeft = CoinConfig.watchDurationSeconds;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_secondsLeft <= 1) {
        timer.cancel();
        setState(() => _secondsLeft = 0);
      } else {
        setState(() => _secondsLeft--);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final canClaim = _secondsLeft == 0;
    final ad = widget.ad;

    return PopScope(
      canPop: canClaim,
      child: AlertDialog(
        title: Row(
          children: [
            Icon(Icons.campaign_rounded, color: Colors.amber.shade800),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                ad.advertiser,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 16),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (ad.bannerUrl != null) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  ad.bannerUrl!,
                  height: 150,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              ),
              const SizedBox(height: 12),
            ] else
              Container(
                height: 110,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  gradient: LinearGradient(
                    colors: [Colors.amber.shade600, Colors.deepOrange.shade400],
                  ),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.play_circle_outline_rounded,
                  size: 52,
                  color: Colors.white,
                ),
              ),
            const SizedBox(height: 12),
            Text(
              ad.title,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
            ),
            const SizedBox(height: 4),
            Text(ad.subtitle, style: const TextStyle(fontSize: 13)),
            const SizedBox(height: 12),
            Text(
              canClaim
                  ? 'Tayangan selesai! Tekan Klaim untuk mendapatkan +${CoinConfig.coinsPerAd} koin.'
                  : 'Menonton iklan... selesai dalam $_secondsLeft detik',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 12,
                color: canClaim ? Colors.green.shade700 : Colors.grey.shade700,
              ),
            ),
          ],
        ),
        actions: [
          if (canClaim)
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: Colors.amber.shade800,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.of(context).pop(true),
              icon: const Icon(Icons.monetization_on_rounded, size: 18),
              label: const Text('Klaim +${CoinConfig.coinsPerAd} Koin'),
            )
          else
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Tutup'),
            ),
        ],
      ),
    );
  }
}
