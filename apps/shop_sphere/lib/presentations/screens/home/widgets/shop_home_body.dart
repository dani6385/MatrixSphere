// matrixsphere/apps/shop_sphere/lib/peresentation/screens/home/shop_body.dart
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_services/shared_services.dart';

import 'package:shop_sphere/navigations/app_extractor.dart';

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
  final TextEditingController _searchController = TextEditingController();

  Position? _currentPosition;
  String? _locationStatus;
  bool _loadingLocation = true;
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
      'shops',
      fromMap: (json, key) => <String, dynamic>{...json, 'id': key},
    );
    unawaited(_initLocation());
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _navigateToSearchingScreen([String? submittedQuery]) {
    final query = (submittedQuery ?? _searchController.text).trim();
    if (query.isEmpty) return;

    FocusScope.of(context).unfocus();

    if (widget.onOpenSearch != null) {
      widget.onOpenSearch!(query);
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SearchingScreen(initialQuery: query),
      ),
    );
  }

  Future<void> _initLocation() async {
    if (!mounted) return;
    setState(() {
      _loadingLocation = true;
      _locationStatus = null;
    });

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (!mounted) return;
        setState(() {
          _loadingLocation = false;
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
          _loadingLocation = false;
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
        _loadingLocation = false;
        _locationStatus = null;
      });
    } catch (e, stack) {
      unawaited(
        AppTelemetryService.instance.recordCrash(
          app: MatrixAppSource.shopSphere,
          error: e,
          stackTrace: stack,
          reason: 'ShopBody._initLocation_error',
          fatal: false,
          extra: {'path': 'shops'},
        ),
      );
      if (!mounted) return;
      setState(() {
        _loadingLocation = false;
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
        AppTelemetryService.instance.recordCrash(
          app: MatrixAppSource.shopSphere,
          error: error,
          stackTrace: stackTrace,
          reason: 'ShopBody.watchShops_error',
          fatal: false,
          extra: {'path': 'shops'},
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

  Widget _buildShopGridCard(
    BuildContext context,
    Map<String, dynamic> shop, {
    required bool showDistance,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final shopName = shop['shopName']?.toString().trim().isNotEmpty == true
        ? shop['shopName'].toString().trim()
        : (shop['name']?.toString().trim().isNotEmpty == true
            ? shop['name'].toString().trim()
            : 'Toko Tanpa Nama');
    final address = shop['address']?.toString().trim().isNotEmpty == true
        ? shop['address'].toString().trim()
        : 'Lokasi belum diatur';
    final bannerUrl = shop['bannerUrl']?.toString().trim() ?? '';
    final photoUrl = shop['photoUrl']?.toString().trim() ?? '';
    final distanceKm = shop['_distanceKm'] as double?;

    return Card(
      clipBehavior: Clip.antiAlias,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      child: InkWell(
        onTap: () {},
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
            if (shop['isActive'] != false && _matchesCategory(shop))
              <String, dynamic>{...shop},
        ];

        final double? userLat = _currentPosition?.latitude;
        final double? userLng = _currentPosition?.longitude;

        final nearbyShops = <Map<String, dynamic>>[];
        if (userLat != null && userLng != null) {
          for (final shop in activeShops) {
            final shopLat = _extractCoord(shop, ['latitude', 'lat']);
            final shopLng = _extractCoord(shop, ['longitude', 'lng', 'lon']);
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
              // Header Home Screen + Kolom Pencarian ke Searching Screen
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Home Shop Sphere',
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      if (_loadingLocation)
                        const Row(
                          children: [
                            SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                            SizedBox(width: 8),
                            Text(
                              'Mengecek lokasi anda...',
                              style: TextStyle(fontSize: 12),
                            ),
                          ],
                        )
                      else if (_currentPosition != null)
                        Text(
                          'Lokasi anda: ${userLat!.toStringAsFixed(5)}, '
                          '${userLng!.toStringAsFixed(5)} • Radius ${_maxRadiusKm.toStringAsFixed(0)} km',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        )
                      else
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                _locationStatus ?? 'Lokasi belum tersedia.',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colorScheme.error,
                                ),
                              ),
                            ),
                            TextButton.icon(
                              onPressed: () => unawaited(_initLocation()),
                              icon: const Icon(Icons.my_location, size: 16),
                              label: const Text('Cek Lokasi'),
                            ),
                          ],
                        ),
                      const SizedBox(height: 12),
                      ValueListenableBuilder<TextEditingValue>(
                        valueListenable: _searchController,
                        builder: (context, value, _) {
                          final hasText = value.text.trim().isNotEmpty;
                          return TextField(
                            controller: _searchController,
                            textInputAction: TextInputAction.search,
                            onSubmitted: (text) =>
                                _navigateToSearchingScreen(text),
                            decoration: InputDecoration(
                              hintText: 'Ketik kata kunci lalu cari...',
                              prefixIcon: const Icon(Icons.search_rounded),
                              suffixIcon: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (hasText)
                                    IconButton(
                                      onPressed: () =>
                                          _searchController.clear(),
                                      icon: const Icon(Icons.close_rounded),
                                      tooltip: 'Hapus',
                                    ),
                                  IconButton(
                                    onPressed: hasText
                                        ? () => _navigateToSearchingScreen()
                                        : null,
                                    icon: Icon(
                                      Icons.arrow_forward_rounded,
                                      color: hasText
                                          ? colorScheme.primary
                                          : theme.disabledColor,
                                    ),
                                    tooltip: 'Buka Searching Screen',
                                  ),
                                ],
                              ),
                              filled: true,
                              fillColor: colorScheme.surfaceContainerHighest
                                  .withValues(alpha: 0.45),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: BorderSide.none,
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),

              // Bagian Rekomendasi Toko Pilihan (Horizontal)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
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
                            final name = shop['shopName']
                                        ?.toString()
                                        .trim()
                                        .isNotEmpty ==
                                    true
                                ? shop['shopName'].toString().trim()
                                : 'Toko Rekomendasi';
                            final bannerUrl =
                                shop['bannerUrl']?.toString().trim() ?? '';
                            final photoUrl =
                                shop['photoUrl']?.toString().trim() ?? '';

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
                                  onTap: () {},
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
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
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
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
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
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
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
