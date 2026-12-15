import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:yuk_hadir/domain/logic/biometric_math.dart';

void main() {
  group('BiometricMath', () {
    test('l2Normalize menghasilkan vektor satuan dengan norm 1.0', () {
      final normalized = BiometricMath.l2Normalize(<double>[3.0, 4.0, 0.0]);
      expect(normalized[0], closeTo(0.6, 1e-6));
      expect(normalized[1], closeTo(0.8, 1e-6));
      final norm = math.sqrt(
        normalized.fold<double>(0.0, (acc, v) => acc + v * v),
      );
      expect(norm, closeTo(1.0, 1e-6));
    });

    test(
      'cosineSimilarity identik bernilai 1.0 dan ortogonal bernilai 0.0',
      () {
        final a = <double>[1.0, 0.0, 0.0];
        final b = <double>[1.0, 0.0, 0.0];
        final c = <double>[0.0, 1.0, 0.0];

        expect(BiometricMath.cosineSimilarity(a, b), closeTo(1.0, 1e-6));
        expect(BiometricMath.cosineSimilarity(a, c), closeTo(0.0, 1e-6));
      },
    );

    test('computeCentroidEmbedding menggabungkan 3 sudut dan menghasilkan L2 unit vector', () {
      final s1 = <double>[1.0, 0.1, 0.0];
      final s2 = <double>[1.0, 0.2, 0.1];
      final s3 = <double>[1.0, -0.1, -0.1];

      final centroid = BiometricMath.computeCentroidEmbedding([s1, s2, s3]);
      expect(centroid.length, 3);
      final norm = math.sqrt(
        centroid.fold<double>(0.0, (acc, v) => acc + v * v),
      );
      expect(norm, closeTo(1.0, 1e-6));
      expect(BiometricMath.cosineSimilarity(centroid, s1), greaterThan(0.95));
    });
  });
}
