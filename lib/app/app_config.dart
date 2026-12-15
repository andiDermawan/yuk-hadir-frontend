/// Konfigurasi global aplikasi Hadira.
abstract final class AppConfig {
  /// Gunakan `false` dan atur `--dart-define=API_BASE_URL=...` untuk backend produksi.
  static const bool useMockApi = bool.fromEnvironment(
    'USE_MOCK_API',
    defaultValue: true,
  );

  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://api.hadira.ac.id/api/v1',
  );

  static const double faceSimilarityThreshold = 0.75;
  static const double maxGpsAccuracyMeters = 50.0;
  static const Duration livenessTimeout = Duration(seconds: 8);
  static const int maxAttachmentBytes = 5 * 1024 * 1024;
  static const String mobileFaceNetAssetPath =
      'assets/models/mobilefacenet.tflite';
  static const String modelVersion = 'mobilefacenet_v1';
}
