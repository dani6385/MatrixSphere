import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;

/// Hasil pengambilan titik koordinat GPS beserta alamat hasil reverse-geocoding.
@immutable
class LocationAddressResult {
  final double latitude;
  final double longitude;
  final String? city;
  final String? address;

  const LocationAddressResult({
    required this.latitude,
    required this.longitude,
    this.city,
    this.address,
  });

  bool get hasAddress =>
      (address != null && address!.trim().isNotEmpty) ||
      (city != null && city!.trim().isNotEmpty);
}

/// Service lokasi lintas platform (Android, iOS, Web) berbasis `geolocator`
/// dan reverse-geocoding OpenStreetMap Nominatim (tanpa API key tambahan).
class LocationService {
  LocationService._();

  /// Mengambil koordinat GPS terkini lalu mencoba mengisi kota & alamat lengkap
  /// secara otomatis. Jika reverse-geocoding gagal (offline/timeout), koordinat
  /// tetap dikembalikan.
  static Future<LocationAddressResult> getCurrentLocationWithAddress({
    Duration positionTimeout = const Duration(seconds: 15),
    Duration geocodeTimeout = const Duration(seconds: 8),
  }) async {
    final bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw StateError(
        'Layanan lokasi (GPS) belum aktif. Silakan aktifkan GPS terlebih dahulu.',
      );
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      throw StateError('Izin akses lokasi ditolak oleh pengguna.');
    }
    if (permission == LocationPermission.deniedForever) {
      throw StateError(
        'Izin lokasi ditolak permanen. Aktifkan izin lokasi di pengaturan perangkat.',
      );
    }

    Position position;
    try {
      position = await Geolocator.getCurrentPosition(
        locationSettings: LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: positionTimeout,
        ),
      );
    } catch (_) {
      final fallback = await Geolocator.getLastKnownPosition();
      if (fallback == null) {
        rethrow;
      }
      position = fallback;
    }

    final reverse = await _reverseGeocode(
      latitude: position.latitude,
      longitude: position.longitude,
      timeout: geocodeTimeout,
    );

    return LocationAddressResult(
      latitude: position.latitude,
      longitude: position.longitude,
      city: reverse.city,
      address: reverse.address,
    );
  }

  static Future<({String? city, String? address})> _reverseGeocode({
    required double latitude,
    required double longitude,
    required Duration timeout,
  }) async {
    try {
      final uri = Uri.https('nominatim.openstreetmap.org', '/reverse', {
        'format': 'jsonv2',
        'lat': latitude.toString(),
        'lon': longitude.toString(),
        'addressdetails': '1',
        'accept-language': 'id',
      });

      final headers = <String, String>{
        'Accept': 'application/json',
        if (!kIsWeb) 'User-Agent': 'MatrixSphereApp/1.0',
      };

      final response = await http.get(uri, headers: headers).timeout(timeout);
      if (response.statusCode != 200) {
        return (city: null, address: null);
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! Map) {
        return (city: null, address: null);
      }

      final addrMap = decoded['address'] is Map
          ? Map<String, dynamic>.from(decoded['address'] as Map)
          : const <String, dynamic>{};

      String? pick(List<String> keys) {
        for (final key in keys) {
          final val = addrMap[key]?.toString().trim() ?? '';
          if (val.isNotEmpty) return val;
        }
        return null;
      }

      final city = pick(const [
        'city',
        'town',
        'county',
        'regency',
        'municipality',
        'state_district',
      ]);

      final parts = <String>[
        if (pick(const ['road', 'pedestrian', 'residential']) != null)
          pick(const ['road', 'pedestrian', 'residential'])!,
        if (pick(const ['house_number']) != null)
          'No. ${pick(const ['house_number'])!}',
        if (pick(const ['village', 'suburb', 'neighbourhood', 'quarter']) !=
            null)
          pick(const ['village', 'suburb', 'neighbourhood', 'quarter'])!,
        if (pick(const ['city_district', 'district']) != null)
          pick(const ['city_district', 'district'])!,
        if (pick(const ['state']) != null) pick(const ['state'])!,
        if (pick(const ['postcode']) != null) pick(const ['postcode'])!,
      ];

      final rawDisplay = decoded['display_name']?.toString().trim() ?? '';
      final address = parts.isNotEmpty
          ? parts.join(', ')
          : (rawDisplay.isNotEmpty ? rawDisplay : null);

      return (city: city, address: address);
    } catch (e) {
      debugPrint('Reverse geocode gagal: $e');
      return (city: null, address: null);
    }
  }
}
