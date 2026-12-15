/// Layanan sinkronisasi waktu server untuk mencegah manipulasi jam HP (Lapis 5).
class ServerTimeService {
  Duration _serverOffset = Duration.zero;
  DateTime? _lastSyncedAt;

  DateTime? get lastSyncedAt => _lastSyncedAt;

  /// Menghitung selisih antara waktu server dan jam lokal perangkat.
  void syncFromServerTime(DateTime serverTime) {
    final localNow = DateTime.now().toUtc();
    _serverOffset = serverTime.toUtc().difference(localNow);
    _lastSyncedAt = serverTime.toUtc();
  }

  /// Perkiraan waktu server saat ini (dalam zona waktu lokal untuk tampilan UI).
  DateTime get now => DateTime.now().toUtc().add(_serverOffset).toLocal();

  /// Perkiraan waktu server saat ini dalam UTC.
  DateTime get nowUtc => DateTime.now().toUtc().add(_serverOffset);
}
