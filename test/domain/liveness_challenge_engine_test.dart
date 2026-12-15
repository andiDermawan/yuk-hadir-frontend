import 'package:flutter_test/flutter_test.dart';
import 'package:yuk_hadir/domain/logic/liveness_challenge_engine.dart';

void main() {
  group('LivenessChallengeEngine', () {
    test('menyelesaikan tantangan kedip + senyum secara valid', () {
      final engine = LivenessChallengeEngine(
        actions: const [LivenessAction.blink, LivenessAction.smile],
        timeout: const Duration(seconds: 8),
      );
      final t0 = DateTime(2026, 12, 10, 9, 0, 0);

      // Frame 1: mata terbuka
      var step = engine.processObservation(
        const FaceObservation(
          faceCount: 1,
          faceWidthRatio: 0.42,
          trackingId: 10,
          leftEyeOpenProbability: 0.9,
          rightEyeOpenProbability: 0.9,
          smilingProbability: 0.1,
        ),
        now: t0,
      );
      expect(step.isAllPassed, isFalse);

      // Frame 2: mata tertutup (kedip)
      step = engine.processObservation(
        const FaceObservation(
          faceCount: 1,
          faceWidthRatio: 0.42,
          trackingId: 10,
          leftEyeOpenProbability: 0.1,
          rightEyeOpenProbability: 0.1,
          smilingProbability: 0.1,
        ),
        now: t0.add(const Duration(seconds: 1)),
      );
      expect(step.completedCount, 0);

      // Frame 3: mata terbuka kembali -> aksi 1 (blink) lulus
      step = engine.processObservation(
        const FaceObservation(
          faceCount: 1,
          faceWidthRatio: 0.42,
          trackingId: 10,
          leftEyeOpenProbability: 0.92,
          rightEyeOpenProbability: 0.88,
          smilingProbability: 0.2,
        ),
        now: t0.add(const Duration(seconds: 2)),
      );
      expect(step.completedCount, 1);
      expect(step.currentAction, LivenessAction.smile);

      // Frame 4: senyum -> semua lulus
      step = engine.processObservation(
        const FaceObservation(
          faceCount: 1,
          faceWidthRatio: 0.42,
          trackingId: 10,
          leftEyeOpenProbability: 0.9,
          rightEyeOpenProbability: 0.9,
          smilingProbability: 0.85,
        ),
        now: t0.add(const Duration(seconds: 3)),
      );
      expect(step.isAllPassed, isTrue);
      expect(step.completedCount, 2);
    });

    test(
      'mereset tantangan jika trackingId wajah berubah di tengah proses',
      () {
        final engine = LivenessChallengeEngine(
          actions: const [LivenessAction.smile, LivenessAction.turnLeft],
        );
        final t0 = DateTime(2026, 12, 10, 9, 0, 0);

        // Lulus aksi pertama dengan trackingId = 1
        final first = engine.processObservation(
          const FaceObservation(
            faceCount: 1,
            faceWidthRatio: 0.45,
            trackingId: 1,
            smilingProbability: 0.9,
          ),
          now: t0,
        );
        expect(first.completedCount, 1);

        // Wajah berganti (trackingId = 2) -> wajib reset!
        final second = engine.processObservation(
          const FaceObservation(
            faceCount: 1,
            faceWidthRatio: 0.45,
            trackingId: 2,
            headEulerAngleY: 20,
          ),
          now: t0.add(const Duration(seconds: 1)),
        );
        expect(second.wasReset, isTrue);
        expect(second.completedCount, 0);
      },
    );

    test('mereset tantangan jika melebihi timeout 8 detik', () {
      final engine = LivenessChallengeEngine(
        actions: const [LivenessAction.smile, LivenessAction.turnRight],
        timeout: const Duration(seconds: 8),
      );
      final t0 = DateTime(2026, 12, 10, 9, 0, 0);

      engine.processObservation(
        const FaceObservation(
          faceCount: 1,
          faceWidthRatio: 0.45,
          trackingId: 5,
          smilingProbability: 0.9,
        ),
        now: t0,
      );

      final lateStep = engine.processObservation(
        const FaceObservation(
          faceCount: 1,
          faceWidthRatio: 0.45,
          trackingId: 5,
          headEulerAngleY: -22,
        ),
        now: t0.add(const Duration(seconds: 9)),
      );
      expect(lateStep.wasReset, isTrue);
      expect(lateStep.completedCount, 0);
    });

    test('EnrollmentPoseValidator merekam 3 sudut setelah stabil 3 frame', () {
      final validator = EnrollmentPoseValidator(requiredStableFrames: 3);

      for (var i = 0; i < 2; i++) {
        final res = validator.evaluate(
          EnrollmentPose.center,
          const FaceObservation(
            faceCount: 1,
            faceWidthRatio: 0.45,
            headEulerAngleY: 1.5,
            headEulerAngleZ: 0.5,
            leftEyeOpenProbability: 0.9,
            rightEyeOpenProbability: 0.9,
          ),
        );
        expect(res.isCaptured, isFalse);
      }

      final capturedCenter = validator.evaluate(
        EnrollmentPose.center,
        const FaceObservation(
          faceCount: 1,
          faceWidthRatio: 0.45,
          headEulerAngleY: 1.5,
          headEulerAngleZ: 0.5,
          leftEyeOpenProbability: 0.9,
          rightEyeOpenProbability: 0.9,
        ),
      );
      expect(capturedCenter.isCaptured, isTrue);
    });
  });
}
