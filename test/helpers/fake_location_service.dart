import 'package:yuk_hadir/data/services/location_service.dart';
import 'package:yuk_hadir/domain/models/campus_location.dart';
import 'package:yuk_hadir/domain/models/security_status.dart';

/// Implementasi [LocationService] deterministik khusus pengujian (tanpa plugin GPS).
class FakeLocationService extends LocationService {
  FakeLocationService({
    this.offsetLat = 0.00010,
    this.offsetLng = 0.00004,
    this.accuracyMeters = 12.0,
    this.isMocked = false,
  });

  final double offsetLat;
  final double offsetLng;
  final double accuracyMeters;
  final bool isMocked;

  @override
  Future<LocationSnapshot> getCurrentLocation({
    required CampusLocation referenceCampus,
  }) async {
    return LocationSnapshot(
      latitude: referenceCampus.latitude + offsetLat,
      longitude: referenceCampus.longitude + offsetLng,
      accuracyMeters: accuracyMeters,
      isMocked: isMocked,
      capturedAt: DateTime.now(),
    );
  }
}
