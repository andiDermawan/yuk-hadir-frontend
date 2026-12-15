import 'package:geolocator/geolocator.dart';

import '../../app/app_config.dart';
import '../../domain/models/campus_location.dart';
import '../../domain/models/security_status.dart';

/// Preset lokasi simulasi khusus mode pengembangan (`AppConfig.useMockApi == true`).
enum SimulationLocationMode {
  realGps('GPS Asli Perangkat'),
  insideCampus('Simulasi: Di Gedung Kampus (12 m)'),
  outsideCampus('Simulasi: Di Luar Kampus (450 m)'),
  poorAccuracy('Simulasi: Akurasi Indoor Buruk (85 m)'),
  fakeGpsActive('Simulasi: Fake GPS Aktif');

  const SimulationLocationMode(this.label);
  final String label;
}

/// Layanan pembacaan lokasi GPS presisi tinggi dengan deteksi Fake GPS (`isMocked`).
class LocationService {
  LocationService({this.allowSimulation = AppConfig.useMockApi})
    : _simulationMode = allowSimulation
          ? SimulationLocationMode.insideCampus
          : SimulationLocationMode.realGps;

  final bool allowSimulation;
  SimulationLocationMode _simulationMode;

  SimulationLocationMode get simulationMode => _simulationMode;

  void setSimulationMode(SimulationLocationMode mode) {
    if (!allowSimulation) return;
    _simulationMode = mode;
  }

  /// Mengambil koordinat GPS terkini atau koordinat simulasi saat mode demo aktif.
  Future<LocationSnapshot> getCurrentLocation({
    required CampusLocation referenceCampus,
  }) async {
    if (allowSimulation &&
        _simulationMode != SimulationLocationMode.realGps) {
      return _buildSimulatedLocation(referenceCampus);
    }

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

  LocationSnapshot _buildSimulatedLocation(CampusLocation campus) {
    final now = DateTime.now();
    switch (_simulationMode) {
      case SimulationLocationMode.insideCampus:
        // Bergeser ~12 meter dari pusat gedung.
        return LocationSnapshot(
          latitude: campus.latitude + 0.00010,
          longitude: campus.longitude + 0.00004,
          accuracyMeters: 12.0,
          isMocked: false,
          capturedAt: now,
        );
      case SimulationLocationMode.outsideCampus:
        // Bergeser ~450 meter ke selatan.
        return LocationSnapshot(
          latitude: campus.latitude - 0.00405,
          longitude: campus.longitude,
          accuracyMeters: 15.0,
          isMocked: false,
          capturedAt: now,
        );
      case SimulationLocationMode.poorAccuracy:
        return LocationSnapshot(
          latitude: campus.latitude + 0.00010,
          longitude: campus.longitude + 0.00004,
          accuracyMeters: 85.0,
          isMocked: false,
          capturedAt: now,
        );
      case SimulationLocationMode.fakeGpsActive:
        return LocationSnapshot(
          latitude: campus.latitude,
          longitude: campus.longitude,
          accuracyMeters: 5.0,
          isMocked: true,
          capturedAt: now,
        );
      case SimulationLocationMode.realGps:
        return LocationSnapshot(
          latitude: campus.latitude,
          longitude: campus.longitude,
          accuracyMeters: 10.0,
          isMocked: false,
          capturedAt: now,
        );
    }
  }
}

class LocationServiceException implements Exception {
  const LocationServiceException(this.message);
  final String message;

  @override
  String toString() => message;
}
