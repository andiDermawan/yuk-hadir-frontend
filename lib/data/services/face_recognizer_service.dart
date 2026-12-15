import 'dart:math' as math;

import 'package:tflite_flutter/tflite_flutter.dart';

import '../../app/app_config.dart';
import '../../domain/logic/biometric_math.dart';
import 'image_preprocessing_isolate.dart';

/// Layanan pengenalan wajah on-device menggunakan TensorFlow Lite (MobileFaceNet).
class FaceRecognizerService {
  FaceRecognizerService({this.skipAssetLoad = false});

  final bool skipAssetLoad;
  Interpreter? _interpreter;
  int _embeddingDimension = 192;

  bool get isInitialized => _interpreter != null || skipAssetLoad;
  int get embeddingDimension => _embeddingDimension;

  /// Memuat model `assets/models/mobilefacenet.tflite` dan membaca dimensi output dinamis.
  Future<void> initialize() async {
    if (skipAssetLoad || _interpreter != null) return;
    final options = InterpreterOptions()..threads = 2;
    final interpreter = await Interpreter.fromAsset(
      AppConfig.mobileFaceNetAssetPath,
      options: options,
    );
    final outputShape = interpreter.getOutputTensor(0).shape;
    if (outputShape.isNotEmpty) {
      _embeddingDimension = outputShape.last;
    }
    _interpreter = interpreter;
  }

  /// Mengekstrak vektor embedding L2-normalized dari frame kamera wajah yang sudah terdeteksi.
  Future<List<double>> extractEmbedding(FacePreprocessRequest request) async {
    await initialize();
    final interpreter = _interpreter;
    if (interpreter == null) {
      throw StateError('Interpreter MobileFaceNet belum siap');
    }

    final inputTensor =
        await ImagePreprocessingIsolate.prepareMobileFaceNetInput(request);

    final outputBuffer = List<List<double>>.generate(
      1,
      (_) => List<double>.filled(_embeddingDimension, 0.0),
      growable: false,
    );

    interpreter.run(inputTensor, outputBuffer);
    return BiometricMath.l2Normalize(outputBuffer.first);
  }

  /// Menghitung Cosine Similarity antara embedding hasil scan dan embedding terdaftar.
  double verifySimilarity({
    required List<double> candidateEmbedding,
    required List<double> enrolledEmbedding,
  }) {
    return BiometricMath.cosineSimilarity(
      candidateEmbedding,
      enrolledEmbedding,
    );
  }

  /// Membuat embedding deterministik khusus simulasi demo saat perangkat tidak memiliki kamera.
  List<double> generateDemoEmbedding({int seed = 42, double jitter = 0.02}) {
    final rng = math.Random(seed);
    final raw = List<double>.generate(_embeddingDimension, (i) {
      final base = math.sin((i + 1) * 0.37 + seed * 0.11);
      final noise = (rng.nextDouble() - 0.5) * jitter;
      return base + noise;
    }, growable: false);
    return BiometricMath.l2Normalize(raw);
  }

  void dispose() {
    _interpreter?.close();
    _interpreter = null;
  }
}
