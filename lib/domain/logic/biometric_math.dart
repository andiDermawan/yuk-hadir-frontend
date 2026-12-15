import 'dart:math' as math;

/// Operasi matematika vektor biometrik untuk model MobileFaceNet.
abstract final class BiometricMath {
  /// Menormalisasi vektor ke panjang satuan (L2 norm = 1.0).
  static List<double> l2Normalize(List<double> vector) {
    if (vector.isEmpty) {
      throw ArgumentError.value(vector, 'vector', 'Vektor tidak boleh kosong');
    }

    var sumSquares = 0.0;
    for (final value in vector) {
      sumSquares += value * value;
    }

    final norm = math.sqrt(sumSquares);
    if (norm <= 1e-12) {
      return List<double>.filled(vector.length, 0.0);
    }

    return vector.map((v) => v / norm).toList(growable: false);
  }

  /// Menghitung Cosine Similarity antara dua vektor embedding (rentang -1.0 s.d. 1.0).
  static double cosineSimilarity(List<double> a, List<double> b) {
    if (a.isEmpty || b.isEmpty) {
      throw ArgumentError('Kedua vektor embedding tidak boleh kosong');
    }
    if (a.length != b.length) {
      throw ArgumentError(
        'Dimensi vektor tidak cocok (${a.length} vs ${b.length})',
      );
    }

    var dot = 0.0;
    var normA = 0.0;
    var normB = 0.0;
    for (var i = 0; i < a.length; i++) {
      dot += a[i] * b[i];
      normA += a[i] * a[i];
      normB += b[i] * b[i];
    }

    final denom = math.sqrt(normA) * math.sqrt(normB);
    if (denom <= 1e-12) {
      return 0.0;
    }
    return (dot / denom).clamp(-1.0, 1.0);
  }

  /// Menghitung rata-rata (centroid) dari beberapa sampel sudut wajah lalu L2-normalize.
  static List<double> computeCentroidEmbedding(List<List<double>> samples) {
    if (samples.isEmpty) {
      throw ArgumentError.value(
        samples,
        'samples',
        'Minimal diperlukan 1 sampel embedding wajah',
      );
    }

    final dim = samples.first.length;
    if (dim == 0) {
      throw ArgumentError('Dimensi sampel embedding tidak boleh 0');
    }

    final normalizedSamples = samples.map((sample) {
      if (sample.length != dim) {
        throw ArgumentError(
          'Semua sampel wajib memiliki dimensi yang sama ($dim)',
        );
      }
      return l2Normalize(sample);
    }).toList();

    final sum = List<double>.filled(dim, 0.0);
    for (final sample in normalizedSamples) {
      for (var i = 0; i < dim; i++) {
        sum[i] += sample[i];
      }
    }

    final mean = sum
        .map((value) => value / normalizedSamples.length)
        .toList(growable: false);
    return l2Normalize(mean);
  }
}
