import 'package:flutter_test/flutter_test.dart';
import 'package:yuk_hadir/domain/logic/geofence_validator.dart';
import 'package:yuk_hadir/domain/models/campus_location.dart';
import 'package:yuk_hadir/domain/models/security_status.dart';

void main() {
  const kampusTi = CampusLocation(
    id: 'loc_ti',
    name: 'Gedung Teknik Informatika',
    latitude: -6.973007,
    longitude: 107.630392,
    radiusMeters: 100,
  );

  const safeDevice = DeviceSecurityStatus(
    deviceId: 'dev_1',
    deviceName: 'Pixel Test',
    isJailbrokenOrRooted: false,
    isMockLocationEnabled: false,
    isRealDevice: true,
    isDeveloperModeEnabled: false,
  );

  group('GeofenceValidator', () {
    test('menerima lokasi valid di dalam radius kampus', () {
      final loc = LocationSnapshot(
        latitude: -6.973100,
        longitude: 107.630420,
        accuracyMeters: 14.0,
        isMocked: false,
        capturedAt: DateTime.now(),
      );

      final result = GeofenceValidator.evaluateLocation(
        location: loc,
        targetLocation: kampusTi,
        deviceSecurity: safeDevice,
      );

      expect(result.isValid, isTrue);
      expect(result.distanceMeters, lessThan(25.0));
      expect(result.failureReason, isNull);
    });

    test('menolak lokasi di luar radius kampus', () {
      final loc = LocationSnapshot(
        latitude: -6.977000,
        longitude: 107.630392,
        accuracyMeters: 12.0,
        isMocked: false,
        capturedAt: DateTime.now(),
      );

      final result = GeofenceValidator.evaluateLocation(
        location: loc,
        targetLocation: kampusTi,
        deviceSecurity: safeDevice,
      );

      expect(result.isValid, isFalse);
      expect(result.failureReason, LocationFailureReason.outsideCampusRadius);
      expect(result.distanceMeters, greaterThan(400.0));
    });

    test('menolak Fake GPS (isMocked == true)', () {
      final loc = LocationSnapshot(
        latitude: kampusTi.latitude,
        longitude: kampusTi.longitude,
        accuracyMeters: 5.0,
        isMocked: true,
        capturedAt: DateTime.now(),
      );

      final result = GeofenceValidator.evaluateLocation(
        location: loc,
        targetLocation: kampusTi,
        deviceSecurity: safeDevice,
      );

      expect(result.isValid, isFalse);
      expect(result.failureReason, LocationFailureReason.mockLocationDetected);
    });

    test('menolak akurasi GPS buruk (> 50m)', () {
      final loc = LocationSnapshot(
        latitude: kampusTi.latitude,
        longitude: kampusTi.longitude,
        accuracyMeters: 78.0,
        isMocked: false,
        capturedAt: DateTime.now(),
      );

      final result = GeofenceValidator.evaluateLocation(
        location: loc,
        targetLocation: kampusTi,
        deviceSecurity: safeDevice,
      );

      expect(result.isValid, isFalse);
      expect(result.failureReason, LocationFailureReason.poorGpsAccuracy);
    });

    test('menolak perangkat yang terdeteksi root/jailbreak', () {
      const rooted = DeviceSecurityStatus(
        deviceId: 'dev_2',
        deviceName: 'Rooted Phone',
        isJailbrokenOrRooted: true,
        isMockLocationEnabled: false,
        isRealDevice: true,
        isDeveloperModeEnabled: true,
      );
      final loc = LocationSnapshot(
        latitude: kampusTi.latitude,
        longitude: kampusTi.longitude,
        accuracyMeters: 10.0,
        isMocked: false,
        capturedAt: DateTime.now(),
      );

      final result = GeofenceValidator.evaluateLocation(
        location: loc,
        targetLocation: kampusTi,
        deviceSecurity: rooted,
      );

      expect(result.isValid, isFalse);
      expect(result.failureReason, LocationFailureReason.deviceCompromised);
    });
  });
}
