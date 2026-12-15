/// Titik koordinat gedung atau area kampus yang diizinkan untuk presensi.
class CampusLocation {
  const CampusLocation({
    required this.id,
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.radiusMeters,
  });

  final String id;
  final String name;
  final double latitude;
  final double longitude;
  final double radiusMeters;
}
