/// Konfigurasi global aplikasi YUKHADIR!.
abstract final class AppConfig {
  /// Default mengarah ke backend lokal via Android Emulator (`10.0.2.2:8080`).
  /// Untuk perangkat fisik di LAN / produksi, override dengan `--dart-define=API_BASE_URL=https://.../api/v1`.
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8080/api/v1',
  );

  static const double faceSimilarityThreshold = 0.75;
  static const double maxGpsAccuracyMeters = 50.0;
  static const Duration livenessTimeout = Duration(seconds: 8);
  static const int maxAttachmentBytes = 5 * 1024 * 1024;
  static const String mobileFaceNetAssetPath =
      'assets/models/mobilefacenet.tflite';
  static const String modelVersion = 'mobilefacenet_v1';
}
