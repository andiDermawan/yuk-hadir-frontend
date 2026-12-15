import 'campus_location.dart';

/// Status integritas perangkat & pengenal perangkat keras untuk Device Binding.
class DeviceSecurityStatus {
  const DeviceSecurityStatus({
    required this.deviceId,
    required this.deviceName,
    required this.isJailbrokenOrRooted,
    required this.isMockLocationEnabled,
    required this.isRealDevice,
    required this.isDeveloperModeEnabled,
  });

  final String deviceId;
  final String deviceName;
  final bool isJailbrokenOrRooted;
  final bool isMockLocationEnabled;
  final bool isRealDevice;
  final bool isDeveloperModeEnabled;

  /// Perangkat dinilai aman apabila tidak di-root/jailbreak dan tidak terdeteksi mock location.
  bool get isSecureForAttendance =>
      !isJailbrokenOrRooted && !isMockLocationEnabled;
}

/// Snapshot koordinat GPS perangkat.
class LocationSnapshot {
  const LocationSnapshot({
    required this.latitude,
    required this.longitude,
    required this.accuracyMeters,
    required this.isMocked,
    required this.capturedAt,
  });

  final double latitude;
  final double longitude;
  final double accuracyMeters;
  final bool isMocked;
  final DateTime capturedAt;
}

/// Alasan penolakan validasi lokasi geofence kampus.
enum LocationFailureReason {
  deviceCompromised,
  mockLocationDetected,
  poorGpsAccuracy,
  outsideCampusRadius,
}

/// Hasil evaluasi geofence terhadap suatu [CampusLocation].
class LocationEvaluation {
  const LocationEvaluation({
    required this.isValid,
    required this.distanceMeters,
    required this.accuracyMeters,
    required this.targetLocation,
    required this.message,
    this.failureReason,
  });

  final bool isValid;
  final double distanceMeters;
  final double accuracyMeters;
  final CampusLocation targetLocation;
  final String message;
  final LocationFailureReason? failureReason;
}
