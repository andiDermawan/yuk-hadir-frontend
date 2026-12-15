import 'dart:math' as math;

import '../models/campus_location.dart';
import '../models/security_status.dart';

/// Validator jarak geografis kampus dan anti-Fake GPS.
abstract final class GeofenceValidator {
  static const double _earthRadiusMeters = 6371000.0;

  /// Menghitung jarak permukaan bumi (meter) menggunakan formula Haversine.
  static double haversineDistanceMeters({
    required double lat1,
    required double lon1,
    required double lat2,
    required double lon2,
  }) {
    final dLat = _degToRad(lat2 - lat1);
    final dLon = _degToRad(lon2 - lon1);
    final rLat1 = _degToRad(lat1);
    final rLat2 = _degToRad(lat2);

    final a =
        math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(rLat1) *
            math.cos(rLat2) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return _earthRadiusMeters * c;
  }

  /// Mengevaluasi apakah perangkat & koordinat GPS memenuhi syarat geofence kampus.
  static LocationEvaluation evaluateLocation({
    required LocationSnapshot location,
    required CampusLocation targetLocation,
    required DeviceSecurityStatus deviceSecurity,
    double maxAllowedAccuracyMeters = 50.0,
  }) {
    final distance = haversineDistanceMeters(
      lat1: location.latitude,
      lon1: location.longitude,
      lat2: targetLocation.latitude,
      lon2: targetLocation.longitude,
    );

    if (deviceSecurity.isJailbrokenOrRooted) {
      return LocationEvaluation(
        isValid: false,
        distanceMeters: distance,
        accuracyMeters: location.accuracyMeters,
        targetLocation: targetLocation,
        failureReason: LocationFailureReason.deviceCompromised,
        message: 'Perangkat terdeteksi root/jailbreak. Presensi diblokir demi keamanan.',
      );
    }

    if (location.isMocked || deviceSecurity.isMockLocationEnabled) {
      return LocationEvaluation(
        isValid: false,
        distanceMeters: distance,
        accuracyMeters: location.accuracyMeters,
        targetLocation: targetLocation,
        failureReason: LocationFailureReason.mockLocationDetected,
        message: 'Fake GPS / Mock Location terdeteksi! Matikan aplikasi lokasi palsu untuk presensi.',
      );
    }

    if (location.accuracyMeters > maxAllowedAccuracyMeters) {
      return LocationEvaluation(
        isValid: false,
        distanceMeters: distance,
        accuracyMeters: location.accuracyMeters,
        targetLocation: targetLocation,
        failureReason: LocationFailureReason.poorGpsAccuracy,
        message:
            'Akurasi GPS masih rendah (${location.accuracyMeters.toStringAsFixed(0)} m, maks ${maxAllowedAccuracyMeters.toStringAsFixed(0)} m). Dekatkan ke jendela atau perbarui GPS.',
      );
    }

    if (distance > targetLocation.radiusMeters) {
      return LocationEvaluation(
        isValid: false,
        distanceMeters: distance,
        accuracyMeters: location.accuracyMeters,
        targetLocation: targetLocation,
        failureReason: LocationFailureReason.outsideCampusRadius,
        message:
            'Kamu berada ${distance.toStringAsFixed(0)} m dari ${targetLocation.name} (maks ${targetLocation.radiusMeters.toStringAsFixed(0)} m).',
      );
    }

    return LocationEvaluation(
      isValid: true,
      distanceMeters: distance,
      accuracyMeters: location.accuracyMeters,
      targetLocation: targetLocation,
      message:
          'Di dalam area ${targetLocation.name} (${distance.toStringAsFixed(0)} m, akurasi ${location.accuracyMeters.toStringAsFixed(0)} m).',
    );
  }

  static double _degToRad(double degrees) => degrees * (math.pi / 180.0);
}
