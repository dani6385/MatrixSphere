// matrixsphere/apps/shop_sphere/lib/peresentation/screens/home/shop_body.dart
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_services/shared_services.dart';

class ShopBody extends StatefulWidget {
  const ShopBody({super.key});

  @override
  State<ShopBody> createState() => _ShopBodyState();
}

class _ShopBodyState extends State<ShopBody> {
  static const double _maxRadiusKm = 5.0;

  late final Stream<List<Map<String, dynamic>>> _shopsStream;
  Position? _currentPosition;
  String? _locationStatus;
  bool _loadingLocation = true;
  String? _lastReportedErrorKey;

  @override
  void initState() {
    super.initState();
    _shopsStream = rtdbService.watchList<Map<String, dynamic>>(
      'shops',
      fromMap: (json, key) => <String, dynamic>{...json, 'id': key},
    );
    unawaited(_initLocation());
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

  @override
  Widget build(BuildContext context) {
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

        if (_loadingLocation) {
          return const Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 12),
                Text('Mengecek lokasi anda...'),
              ],
            ),
          );
        }

        if (_currentPosition == null) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _locationStatus ?? 'Lokasi belum tersedia.',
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
          );
        }

        final userLat = _currentPosition!.latitude;
        final userLng = _currentPosition!.longitude;

        final nearbyShops = <Map<String, dynamic>>[];
        for (final shop in snapshot.data ?? const <Map<String, dynamic>>[]) {
          if (shop['isActive'] == false) continue;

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

        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: nearbyShops.length + 1,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            if (index == 0) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Toko terdekat dari lokasi anda',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Radius ${_maxRadiusKm.toStringAsFixed(0)} km • '
                    '${userLat.toStringAsFixed(5)}, ${userLng.toStringAsFixed(5)}',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade600,
                    ),
                  ),
                  if (nearbyShops.isEmpty) ...[
                    const SizedBox(height: 24),
                    const Center(
                      child: Text(
                        'Tidak ada toko aktif dalam radius 5 km dari lokasi anda.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                ],
              );
            }

            final shop = nearbyShops[index - 1];
            final shopName =
                shop['shopName']?.toString().trim().isNotEmpty == true
                    ? shop['shopName'].toString().trim()
                    : 'Toko Tanpa Nama';
            final address = shop['address']?.toString().trim() ?? '-';
            final bannerUrl = shop['bannerUrl']?.toString().trim() ?? '';
            final photoUrl = shop['photoUrl']?.toString().trim() ?? '';
            final distanceKm = (shop['_distanceKm'] as double?) ?? 0.0;

            return Card(
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (bannerUrl.isNotEmpty)
                    Image.network(
                      bannerUrl,
                      height: 130,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                  ListTile(
                    leading: CircleAvatar(
                      backgroundImage:
                          photoUrl.isNotEmpty ? NetworkImage(photoUrl) : null,
                      child: photoUrl.isEmpty
                          ? const Icon(Icons.storefront_outlined)
                          : null,
                    ),
                    title: Text(
                      shopName,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      '$address\nJarak: ${distanceKm.toStringAsFixed(2)} km',
                    ),
                    isThreeLine: true,
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {
                      // Arahkan ke halaman detail toko memakai shop['id'] / shop['shopId']
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}