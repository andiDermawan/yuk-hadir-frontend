import 'package:geolocator/geolocator.dart';

import '../../domain/models/campus_location.dart';
import '../../domain/models/security_status.dart';

/// Layanan pembacaan lokasi GPS presisi tinggi dengan deteksi Fake GPS (`isMocked`).
class LocationService {
  const LocationService();

  /// Mengambil koordinat GPS terkini langsung dari sensor perangkat.
  Future<LocationSnapshot> getCurrentLocation({
    required CampusLocation referenceCampus,
  }) async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw const LocationServiceException(
        'Layanan GPS perangkat sedang nonaktif. Aktifkan lokasi terlebih dahulu.',
      );
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      throw const LocationServiceException(
        'Izin akses lokasi ditolak. Izinkan lokasi presisi untuk verifikasi area kampus.',
      );
    }

    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.best,
        timeLimit: Duration(seconds: 12),
      ),
    );

    return LocationSnapshot(
      latitude: position.latitude,
      longitude: position.longitude,
      accuracyMeters: position.accuracy,
      isMocked: position.isMocked,
      capturedAt: position.timestamp,
    );
  }
}

class LocationServiceException implements Exception {
  const LocationServiceException(this.message);
  final String message;

  @override
  String toString() => message;
}
