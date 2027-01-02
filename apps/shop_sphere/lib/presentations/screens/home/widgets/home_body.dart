// matrixsphere/apps/shop_sphere/lib/peresentation/screens/home/shop_body.dart
import 'dart:async';
import 'dart:math' as math;

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';
import 'package:matrix_sphere/presentations/features/wallet/data/coin_service.dart';
import 'package:shared_core/shared_core.dart';
import 'package:shared_services/shared_services.dart';
import 'package:shop_sphere/navigations/app_extractor.dart';
import 'package:shop_sphere/presentations/features/coins/coin_ads_screen.dart';


class ShopBody extends StatefulWidget {
  final ValueChanged<String>? onOpenSearch;

  const ShopBody({
    super.key,
    this.onOpenSearch,
  });

  @override
  State<ShopBody> createState() => _ShopBodyState();
}

class _ShopBodyState extends State<ShopBody> {
  static const double _maxRadiusKm = 5.0;

  late final Stream<List<Map<String, dynamic>>> _shopsStream;
  StreamSubscription<User?>? _authSub;
  StreamSubscription<DatabaseEvent>? _walletSub;
  StreamSubscription<int>? _coinSub;
  String? _subscribedWalletUid;
  num _walletBalance = 0;
  int _coinBalance = 0;
  bool _obscureBalance = false;
  bool _isWalletLoading = false;

  Position? _currentPosition;
  String? _locationStatus;
  String? _lastReportedErrorKey;

  int _selectedSectionIndex = 0; // 0: Toko Terdekat (Grid), 1: Semua Toko (Grid)
  String _selectedCategory = 'Semua';

  static const List<String> _categories = [
    'Semua',
    'Rekomendasi',
    'Elektronik',
    'Fashion',
    'Kuliner',
    'Kebutuhan Harian',
  ];

  @override
  void initState() {
    super.initState();
    _shopsStream = rtdbService.watchList<Map<String, dynamic>>(
      'shopId',
      fromMap: (json, key) => <String, dynamic>{...json, 'id': key},
    );
    _bindWalletStream(FirebaseAuth.instance.currentUser?.uid);
    _authSub = FirebaseAuth.instance.authStateChanges().listen((user) {
      _bindWalletStream(user?.uid);
    });
    unawaited(_initLocation());
  }

  @override
  void dispose() {
    unawaited(_authSub?.cancel());
    unawaited(_walletSub?.cancel());
    unawaited(_coinSub?.cancel());
    super.dispose();
  }

  void _bindWalletStream(String? rawUid) {
    final uid = rawUid?.trim() ?? '';
    if (_subscribedWalletUid == uid) return;
    _subscribedWalletUid = uid;

    unawaited(_walletSub?.cancel());
    unawaited(_coinSub?.cancel());
    _walletSub = null;
    _coinSub = null;

    if (uid.isEmpty) {
      if (mounted) {
        setState(() {
          _walletBalance = 0;
          _coinBalance = 0;
          _isWalletLoading = false;
        });
      }
      return;
    }

    if (mounted) {
      setState(() => _isWalletLoading = true);
    }

    _walletSub = FirebaseDatabase.instance.ref('wallets/$uid').onValue.listen(
      (event) {
        final raw = event.snapshot.value;
        final map = SafeParse.asStringMap(raw);
        final balance = SafeParse.asNum(map['balance'] ?? map['balanceIdr']);
        if (!mounted || _subscribedWalletUid != uid) return;
        setState(() {
          _walletBalance = balance;
          _isWalletLoading = false;
        });
      },
      onError: (_) {
        if (!mounted || _subscribedWalletUid != uid) return;
        setState(() {
          _walletBalance = 0;
          _isWalletLoading = false;
        });
      },
    );

    _coinSub = CoinService.watchBalance(uid).listen(
      (coins) {
        if (!mounted || _subscribedWalletUid != uid) return;
        setState(() => _coinBalance = coins);
      },
      onError: (_) {
        if (!mounted || _subscribedWalletUid != uid) return;
        setState(() => _coinBalance = 0);
      },
    );
  }

  Widget _buildWalletCard(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final user = FirebaseAuth.instance.currentUser;
    final isSignedIn = user != null && !user.isAnonymous;
    final balanceText = _isWalletLoading
        ? 'Memuat...'
        : !isSignedIn
        ? 'Ketuk untuk lihat saldo'
        : _obscureBalance
        ? 'Rp ••••••'
        : CurrencyFormatter.formatRupiah(_walletBalance);

    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      sliver: SliverToBoxAdapter(
        child: Card(
          elevation: 0,
          margin: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: scheme.primary.withValues(alpha: 0.35)),
          ),
          child: InkWell(
            onTap: () => unawaited(AppNavigation.pushToWallet(context)),
            child: Ink(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    scheme.primary.withValues(alpha: 0.16),
                    scheme.primaryContainer.withValues(alpha: 0.45),
                  ],
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: scheme.primary.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.account_balance_wallet_rounded,
                        color: scheme.primary,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Saldo Wallet',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: scheme.onSurfaceVariant,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            balanceText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 6),
                          InkWell(
                            borderRadius: BorderRadius.circular(999),
                            onTap: () => unawaited(
                              Navigator.of(context).push<void>(
                                MaterialPageRoute<void>(
                                  builder: (_) => const CoinAdsScreen(),
                                ),
                              ),
                            ),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.amber.withValues(alpha: 0.22),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: Colors.amber.shade700.withValues(
                                    alpha: 0.45,
                                  ),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.monetization_on_rounded,
                                    size: 14,
                                    color: Colors.amber.shade800,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    '${CurrencyFormatter.formatNumber(_coinBalance)} Koin • Tonton Iklan',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: Colors.amber.shade900,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 10.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (isSignedIn)
                      IconButton(
                        tooltip: _obscureBalance
                            ? 'Tampilkan saldo'
                            : 'Sembunyikan saldo',
                        onPressed: () =>
                            setState(() => _obscureBalance = !_obscureBalance),
                        icon: Icon(
                          _obscureBalance
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                          size: 20,
                        ),
                      ),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: scheme.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _initLocation() async {
    if (!mounted) return;
    setState(() {
      _locationStatus = null;
    });

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (!mounted) return;
        setState(() {
          _locationStatus = 'Layanan lokasi (GPS) nonaktif.';
        });
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (!mounted) return;
        setState(() {
          _locationStatus = 'Izin lokasi belum diberikan.';
        });
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      if (!mounted) return;
      setState(() {
        _currentPosition = position;
        _locationStatus = null;
      });
    } catch (e, stack) {
      unawaited(
        UnifiedService.instance.recordCrash(
          app: MatrixAppSource.shopSphere,
          error: e,
          stackTrace: stack,
          reason: 'ShopBody._initLocation_error',
          fatal: false,
          extra: {'path': 'shopId'},
        ),
      );
      if (!mounted) return;
      setState(() {
        _locationStatus = 'Gagal mendeteksi lokasi: $e';
      });
    }
  }

  double? _extractCoord(Map<String, dynamic> shop, List<String> keys) {
    for (final key in keys) {
      final raw = shop[key];
      if (raw is num) return raw.toDouble();
      if (raw is String) {
        final parsed = double.tryParse(raw.trim());
        if (parsed != null) return parsed;
      }
    }
    return null;
  }

  double _calculateDistanceKm(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    const double earthRadiusKm = 6371.0;
    final dLat = _degToRad(lat2 - lat1);
    final dLon = _degToRad(lon2 - lon1);

    final a = math.pow(math.sin(dLat / 2), 2) +
        math.cos(_degToRad(lat1)) *
            math.cos(_degToRad(lat2)) *
            math.pow(math.sin(dLon / 2), 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return earthRadiusKm * c;
  }

  double _degToRad(double deg) => deg * (math.pi / 180.0);

  void _reportShopErrorOnce(Object error, StackTrace? stackTrace) {
    final String errorKey =
        '${error.toString()}|${stackTrace?.toString() ?? ''}';
    if (_lastReportedErrorKey == errorKey) return;
    _lastReportedErrorKey = errorKey;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(
        UnifiedService.instance.recordCrash(
          app: MatrixAppSource.shopSphere,
          error: error,
          stackTrace: stackTrace,
          reason: 'ShopBody.watchShops_error',
          fatal: false,
          extra: {'path': 'shopId'},
        ),
      );
    });
  }

  bool _matchesCategory(Map<String, dynamic> shop) {
    if (_selectedCategory == 'Semua') return true;
    final category = (shop['category'] ?? shop['kategori'] ?? '')
        .toString()
        .toLowerCase()
        .trim();
    if (_selectedCategory == 'Rekomendasi') {
      return shop['isRecommended'] == true ||
          shop['recommended'] == true ||
          category.contains('rekomendasi') ||
          category.isEmpty;
    }
    return category.contains(_selectedCategory.toLowerCase());
  }

  Widget _buildShopImage(
    BuildContext context, {
    required String bannerUrl,
    required String photoUrl,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final primaryImage = bannerUrl.isNotEmpty ? bannerUrl : photoUrl;
    final secondaryImage =
        bannerUrl.isNotEmpty && photoUrl.isNotEmpty && photoUrl != bannerUrl
            ? photoUrl
            : '';

    Widget placeholder() {
      return Container(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.55),
        alignment: Alignment.center,
        child: Icon(
          Icons.storefront_rounded,
          size: 36,
          color: colorScheme.onSurfaceVariant,
        ),
      );
    }

    if (primaryImage.isEmpty) {
      return placeholder();
    }

    return Image.network(
      primaryImage,
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      loadingBuilder: (context, child, loadingProgress) {
        if (loadingProgress == null) return child;
        return Container(
          color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
          alignment: Alignment.center,
          child: const SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        );
      },
      errorBuilder: (_, _, _) {
        if (secondaryImage.isNotEmpty) {
          return Image.network(
            secondaryImage,
            fit: BoxFit.cover,
            width: double.infinity,
            height: double.infinity,
            errorBuilder: (_, _, _) => placeholder(),
          );
        }
        return placeholder();
      },
    );
  }

  void _openShopDetail(BuildContext context, Map<String, dynamic> shop) {
    final fallbackId = (shop['id'] ?? shop['shopId'] ?? '').toString().trim();
    if (fallbackId.isEmpty) return;
    final info = ShopDetailInfo.fromMap(shop, fallbackShopId: fallbackId);
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ShopDetailScreen(initialShop: info),
      ),
    );
  }

  Widget _buildShopGridCard(
    BuildContext context,
    Map<String, dynamic> shop, {
    required bool showDistance,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final info = ShopDetailInfo.fromMap(
      shop,
      fallbackShopId: (shop['id'] ?? shop['shopId'] ?? '').toString().trim(),
    );

    final shopName = info.name;
    final address = info.address.isNotEmpty
        ? info.address
        : 'Lokasi belum diatur';
    final bannerUrl = info.bannerUrl;
    final photoUrl = info.logoUrl;
    final distanceKm = info.distanceKm;

    return Card(
      clipBehavior: Clip.antiAlias,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      child: InkWell(
        onTap: () => _openShopDetail(context, shop),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 6,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _buildShopImage(
                    context,
                    bannerUrl: bannerUrl,
                    photoUrl: photoUrl,
                  ),
                  if (showDistance && distanceKm != null)
                    Positioned(
                      top: 8,
                      left: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.65),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.location_on_rounded,
                              size: 12,
                              color: Colors.white,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              '${distanceKm.toStringAsFixed(1)} km',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              flex: 5,
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 12,
                          backgroundColor: colorScheme.primaryContainer,
                          backgroundImage:
                              photoUrl.isNotEmpty ? NetworkImage(photoUrl) : null,
                          child: photoUrl.isEmpty
                              ? Icon(
                                  Icons.storefront_outlined,
                                  size: 13,
                                  color: colorScheme.primary,
                                )
                              : null,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            shopName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Expanded(
                      child: Text(
                        address,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Lihat Toko',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: colorScheme.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Icon(
                          Icons.arrow_forward_rounded,
                          size: 15,
                          color: colorScheme.primary,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _shopsStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          final Object errorObj = snapshot.error!;
          _reportShopErrorOnce(errorObj, snapshot.stackTrace);

          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Gagal memuat data toko: ${snapshot.error}',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }

        if (snapshot.hasData) {
          _lastReportedErrorKey = null;
        }

        final activeShops = <Map<String, dynamic>>[
          for (final shop in snapshot.data ?? const <Map<String, dynamic>>[])
            if (shop['isActive'] != false &&
                shop['active'] != false &&
                !const <String>{
                  'pending',
                  'rejected',
                  'inactive',
                  'blocked',
                }.contains((shop['status'] ?? '').toString().trim().toLowerCase()) &&
                _matchesCategory(shop))
              <String, dynamic>{...shop},
        ];

        final double? userLat = _currentPosition?.latitude;
        final double? userLng = _currentPosition?.longitude;

        final nearbyShops = <Map<String, dynamic>>[];
        if (userLat != null && userLng != null) {
          for (final shop in activeShops) {
            final companyProfile = shop['company_profile'] is Map
                ? Map<String, dynamic>.from(shop['company_profile'] as Map)
                : const <String, dynamic>{};
            final shopLat =
                _extractCoord(shop, ['latitude', 'lat']) ??
                _extractCoord(companyProfile, ['latitude', 'lat']);
            final shopLng =
                _extractCoord(shop, ['longitude', 'lng', 'lon']) ??
                _extractCoord(companyProfile, ['longitude', 'lng', 'lon']);
            if (shopLat == null || shopLng == null) continue;

            final distanceKm = _calculateDistanceKm(
              userLat,
              userLng,
              shopLat,
              shopLng,
            );
            if (distanceKm <= _maxRadiusKm) {
              nearbyShops.add(<String, dynamic>{
                ...shop,
                '_distanceKm': distanceKm,
              });
            }
          }
          nearbyShops.sort((a, b) {
            final da = (a['_distanceKm'] as double?) ?? double.infinity;
            final db = (b['_distanceKm'] as double?) ?? double.infinity;
            return da.compareTo(db);
          });
        }

        final recommendedShops = activeShops.where((shop) {
          return shop['isRecommended'] == true || shop['recommended'] == true;
        }).toList();
        final highlightRecommendations =
            recommendedShops.isNotEmpty ? recommendedShops : activeShops;

        final displayedShops =
            _selectedSectionIndex == 0 ? nearbyShops : activeShops;

        return SafeArea(
          child: CustomScrollView(
            slivers: [
              // Kartu Saldo Wallet (ketuk untuk membuka WalletScreen)
              _buildWalletCard(context),

              // Bagian Rekomendasi Toko Pilihan (Horizontal)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                sliver: SliverToBoxAdapter(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Rekomendasi Untuk Anda',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '${highlightRecommendations.length} toko',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: highlightRecommendations.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        child: Text(
                          'Belum ada rekomendasi toko untuk kategori ini.',
                          style: theme.textTheme.bodySmall,
                        ),
                      )
                    : SizedBox(
                        height: 168,
                        child: ListView.separated(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          scrollDirection: Axis.horizontal,
                          itemCount: highlightRecommendations.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 12),
                          itemBuilder: (context, index) {
                            final shop = highlightRecommendations[index];
                            final info = ShopDetailInfo.fromMap(
                              shop,
                              fallbackShopId:
                                  (shop['id'] ?? shop['shopId'] ?? '')
                                      .toString()
                                      .trim(),
                            );
                            final name = info.name;
                            final bannerUrl = info.bannerUrl;
                            final photoUrl = info.logoUrl;

                            return SizedBox(
                              width: 220,
                              child: Card(
                                clipBehavior: Clip.antiAlias,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  side: BorderSide(
                                    color: colorScheme.outlineVariant,
                                  ),
                                ),
                                child: InkWell(
                                  onTap: () => _openShopDetail(context, shop),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: _buildShopImage(
                                          context,
                                          bannerUrl: bannerUrl,
                                          photoUrl: photoUrl,
                                        ),
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.all(10),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              name,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: theme.textTheme.titleSmall
                                                  ?.copyWith(
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              'Direkomendasikan',
                                              style: theme.textTheme.labelSmall
                                                  ?.copyWith(
                                                color: colorScheme.primary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
              ),

              // Filter Kategori
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
                sliver: SliverToBoxAdapter(
                  child: Text(
                    'Kategori Toko',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 40,
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    scrollDirection: Axis.horizontal,
                    itemCount: _categories.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final category = _categories[index];
                      return ChoiceChip(
                        label: Text(category),
                        selected: _selectedCategory == category,
                        onSelected: (_) {
                          setState(() => _selectedCategory = category);
                        },
                      );
                    },
                  ),
                ),
              ),

              // Toggle mode Grid: Toko Terdekat vs Daftar Semua Toko
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                sliver: SliverToBoxAdapter(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          _selectedSectionIndex == 0
                              ? 'Toko Terdekat dari Lokasi Anda'
                              : 'Daftar Toko',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      SegmentedButton<int>(
                        showSelectedIcon: false,
                        segments: const [
                          ButtonSegment<int>(
                            value: 0,
                            label: Text('Terdekat'),
                          ),
                          ButtonSegment<int>(
                            value: 1,
                            label: Text('Semua Toko'),
                          ),
                        ],
                        selected: <int>{_selectedSectionIndex},
                        onSelectionChanged: (selection) {
                          setState(() {
                            _selectedSectionIndex = selection.first;
                          });
                        },
                      ),
                    ],
                  ),
                ),
              ),

              // Konten Grid Toko Terdekat / Daftar Toko
              if (_selectedSectionIndex == 0 && _currentPosition == null)
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    12,
                    16,
                    110 + MediaQuery.viewPaddingOf(context).bottom,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: Card(
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(color: colorScheme.outlineVariant),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          children: [
                            Text(
                              _locationStatus ??
                                  'Aktifkan lokasi untuk melihat toko terdekat dalam radius ${_maxRadiusKm.toStringAsFixed(0)} km.',
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 12),
                            ElevatedButton.icon(
                              onPressed: () => unawaited(_initLocation()),
                              icon: const Icon(Icons.my_location),
                              label: const Text('Cek Ulang Lokasi'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                )
              else if (displayedShops.isEmpty)
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    16,
                    16,
                    110 + MediaQuery.viewPaddingOf(context).bottom,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: Center(
                      child: Text(
                        _selectedSectionIndex == 0
                            ? 'Tidak ada toko aktif dalam radius ${_maxRadiusKm.toStringAsFixed(0)} km dari lokasi anda.'
                            : 'Belum ada data toko aktif untuk kategori ini.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    0,
                    16,
                    110 + MediaQuery.viewPaddingOf(context).bottom,
                  ),
                  sliver: SliverGrid(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 0.76,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        return _buildShopGridCard(
                          context,
                          displayedShops[index],
                          showDistance: _selectedSectionIndex == 0,
                        );
                      },
                      childCount: displayedShops.length,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
