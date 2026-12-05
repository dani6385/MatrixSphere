import 'package:geolocator/geolocator.dart';
import 'package:shared_services/shared_services.dart';

class CurrentLocationResult {
  final String latitude;
  final String longitude;
  final String? address;

  const CurrentLocationResult({
    required this.latitude,
    required this.longitude,
    this.address,
  });
}

class CompanyLocationService {
  Future<CurrentLocationResult> fetchCurrentLocation({
    bool includeAddress = false,
  }) async {
    final bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw Exception(
        'Layanan GPS tidak aktif. Harap aktifkan lokasi perangkat.',
      );
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      throw Exception('Izin akses lokasi ditolak.');
    }

    final Position position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
      ),
    );

    String? resolvedAddress;
    if (includeAddress) {
      resolvedAddress = await sharedApiClient.reverseGeocode(
        lat: position.latitude,
        lng: position.longitude,
      );
    }

    return CurrentLocationResult(
      latitude: position.latitude.toStringAsFixed(6),
      longitude: position.longitude.toStringAsFixed(6),
      address: resolvedAddress,
    );
  }
}