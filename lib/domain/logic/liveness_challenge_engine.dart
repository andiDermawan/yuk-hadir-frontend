import 'dart:math' as math;

/// Aksi tantangan liveness acak untuk mencegah spoofing foto/video.
enum LivenessAction {
  blink,
  smile,
  turnLeft,
  turnRight;

  String get instruction => switch (this) {
    LivenessAction.blink => 'Kedipkan kedua mata kamu sekarang',
    LivenessAction.smile => 'Tersenyumlah ke arah kamera',
    LivenessAction.turnLeft => 'Tengokkan wajah sedikit ke KIRI',
    LivenessAction.turnRight => 'Tengokkan wajah sedikit ke KANAN',
  };

  String get apiValue => switch (this) {
    LivenessAction.blink => 'BLINK',
    LivenessAction.smile => 'SMILE',
    LivenessAction.turnLeft => 'TURN_LEFT',
    LivenessAction.turnRight => 'TURN_RIGHT',
  };
}

/// Sudut pendaftaran wajah 3-titik untuk pembentukan centroid embedding.
enum EnrollmentPose {
  center,
  slightlyLeft,
  slightlyRight;

  String get title => switch (this) {
    EnrollmentPose.center => '1/3 • Hadap Lurus ke Depan',
    EnrollmentPose.slightlyLeft => '2/3 • Serong Sedikit ke Kiri',
    EnrollmentPose.slightlyRight => '3/3 • Serong Sedikit ke Kanan',
  };

  String get instruction => switch (this) {
    EnrollmentPose.center =>
      'Posisikan wajah di tengah oval dan lihat lurus ke kamera.',
    EnrollmentPose.slightlyLeft =>
      'Putar kepala sedikit ke kiri (±12°) tanpa keluar dari bingkai.',
    EnrollmentPose.slightlyRight =>
      'Putar kepala sedikit ke kanan (±12°) tanpa keluar dari bingkai.',
  };
}

/// Data observasi wajah hasil deteksi ML Kit (terabstraksi agar mudah diuji unit test).
class FaceObservation {
  const FaceObservation({
    required this.faceCount,
    required this.faceWidthRatio,
    this.trackingId,
    this.headEulerAngleY,
    this.headEulerAngleZ,
    this.leftEyeOpenProbability,
    this.rightEyeOpenProbability,
    this.smilingProbability,
  });

  final int faceCount;
  final double faceWidthRatio;
  final int? trackingId;
  final double? headEulerAngleY;
  final double? headEulerAngleZ;
  final double? leftEyeOpenProbability;
  final double? rightEyeOpenProbability;
  final double? smilingProbability;
}

/// Hasil evaluasi frame untuk tantangan liveness presensi.
class LivenessStepResult {
  const LivenessStepResult({
    required this.isAllPassed,
    required this.wasReset,
    required this.completedCount,
    required this.totalCount,
    required this.instruction,
    this.currentAction,
    this.warningMessage,
  });

  final bool isAllPassed;
  final bool wasReset;
  final int completedCount;
  final int totalCount;
  final LivenessAction? currentAction;
  final String instruction;
  final String? warningMessage;
}

/// Mesin status untuk Active Random Liveness Challenge (Lapis 1 Anti-Curang).
class LivenessChallengeEngine {
  LivenessChallengeEngine({
    List<LivenessAction>? actions,
    this.timeout = const Duration(seconds: 8),
    this.minFaceWidthRatio = 0.28,
    math.Random? random,
  }) : actions = actions ?? _pickRandomPair(random ?? math.Random()) {
    if (this.actions.isEmpty) {
      throw ArgumentError('Minimal harus ada 1 aksi liveness');
    }
  }

  final List<LivenessAction> actions;
  final Duration timeout;
  final double minFaceWidthRatio;

  int _currentIndex = 0;
  int? _lockedTrackingId;
  DateTime? _startedAt;
  bool _sawEyesOpenBeforeBlink = false;
  bool _sawEyesClosedDuringBlink = false;

  int get currentIndex => _currentIndex;
  int? get lockedTrackingId => _lockedTrackingId;
  bool get isCompleted => _currentIndex >= actions.length;

  /// Sisa waktu tantangan (detik) sebelum timeout.
  int remainingSecondsAt(DateTime now) {
    final startedAt = _startedAt;
    if (startedAt == null) return timeout.inSeconds;
    final elapsed = now.difference(startedAt);
    final remaining = timeout - elapsed;
    if (remaining.isNegative) return 0;
    return remaining.inSeconds.clamp(0, timeout.inSeconds);
  }

  static List<LivenessAction> _pickRandomPair(math.Random rng) {
    final pool = List<LivenessAction>.from(LivenessAction.values)..shuffle(rng);
    return pool.take(2).toList(growable: false);
  }

  /// Mengatur ulang tantangan dari awal.
  void reset() {
    _currentIndex = 0;
    _lockedTrackingId = null;
    _startedAt = null;
    _resetBlinkPhase();
  }

  void _resetBlinkPhase() {
    _sawEyesOpenBeforeBlink = false;
    _sawEyesClosedDuringBlink = false;
  }

  /// Memproses satu frame observasi wajah pada waktu [now].
  LivenessStepResult processObservation(
    FaceObservation observation, {
    required DateTime now,
  }) {
    if (isCompleted) {
      return LivenessStepResult(
        isAllPassed: true,
        wasReset: false,
        completedCount: actions.length,
        totalCount: actions.length,
        instruction: 'Verifikasi liveness selesai, mencocokkan wajah...',
      );
    }

    if (observation.faceCount == 0) {
      return _pauseWithoutReset(
        'Wajah tidak terdeteksi. Hadapkan wajah ke kamera.',
      );
    }

    if (observation.faceCount > 1) {
      reset();
      return LivenessStepResult(
        isAllPassed: false,
        wasReset: true,
        completedCount: 0,
        totalCount: actions.length,
        currentAction: actions.first,
        instruction: actions.first.instruction,
        warningMessage: 'Terdeteksi lebih dari 1 wajah. Pastikan hanya kamu di depan kamera.',
      );
    }

    if (observation.faceWidthRatio < minFaceWidthRatio) {
      return _pauseWithoutReset(
        'Wajah terlalu jauh. Dekatkan wajah ke kamera.',
      );
    }

    final tiltZ = (observation.headEulerAngleZ ?? 0).abs();
    if (tiltZ > 20.0) {
      return _pauseWithoutReset('Posisikan kepala lebih tegak.');
    }

    // Kunci trackingId wajah pertama untuk mencegah penukaran foto/HP di tengah sesi.
    if (observation.trackingId != null) {
      if (_lockedTrackingId == null) {
        _lockedTrackingId = observation.trackingId;
      } else if (_lockedTrackingId != observation.trackingId) {
        reset();
        return LivenessStepResult(
          isAllPassed: false,
          wasReset: true,
          completedCount: 0,
          totalCount: actions.length,
          currentAction: actions.first,
          instruction: actions.first.instruction,
          warningMessage: 'Wajah berganti di tengah verifikasi! Tantangan diulang dari awal.',
        );
      }
    }

    _startedAt ??= now;
    if (now.difference(_startedAt!) > timeout) {
      reset();
      return LivenessStepResult(
        isAllPassed: false,
        wasReset: true,
        completedCount: 0,
        totalCount: actions.length,
        currentAction: actions.first,
        instruction: actions.first.instruction,
        warningMessage:
            'Waktu tantangan habis (${timeout.inSeconds} detik). Silakan ulangi.',
      );
    }

    final currentAction = actions[_currentIndex];
    final actionPassed = _evaluateAction(currentAction, observation);

    if (actionPassed) {
      _currentIndex++;
      _resetBlinkPhase();
      if (isCompleted) {
        return LivenessStepResult(
          isAllPassed: true,
          wasReset: false,
          completedCount: actions.length,
          totalCount: actions.length,
          instruction: 'Liveness lulus! Mengekstrak fitur wajah...',
        );
      }
      final nextAction = actions[_currentIndex];
      return LivenessStepResult(
        isAllPassed: false,
        wasReset: false,
        completedCount: _currentIndex,
        totalCount: actions.length,
        currentAction: nextAction,
        instruction: nextAction.instruction,
      );
    }

    return LivenessStepResult(
      isAllPassed: false,
      wasReset: false,
      completedCount: _currentIndex,
      totalCount: actions.length,
      currentAction: currentAction,
      instruction: currentAction.instruction,
    );
  }

  LivenessStepResult _pauseWithoutReset(String warning) {
    final currentAction = actions[_currentIndex];
    return LivenessStepResult(
      isAllPassed: false,
      wasReset: false,
      completedCount: _currentIndex,
      totalCount: actions.length,
      currentAction: currentAction,
      instruction: currentAction.instruction,
      warningMessage: warning,
    );
  }

  bool _evaluateAction(LivenessAction action, FaceObservation obs) {
    switch (action) {
      case LivenessAction.blink:
        final left = obs.leftEyeOpenProbability;
        final right = obs.rightEyeOpenProbability;
        if (left == null || right == null) return false;
        final eyesOpen = left > 0.65 && right > 0.65;
        final eyesClosed = left < 0.28 && right < 0.28;
        if (!_sawEyesOpenBeforeBlink) {
          if (eyesOpen) {
            _sawEyesOpenBeforeBlink = true;
          }
          return false;
        }
        if (!_sawEyesClosedDuringBlink) {
          if (eyesClosed) {
            _sawEyesClosedDuringBlink = true;
          }
          return false;
        }
        return eyesOpen;

      case LivenessAction.smile:
        final smile = obs.smilingProbability;
        return smile != null && smile > 0.72;

      case LivenessAction.turnLeft:
        // Di ML Kit, menoleh ke kiri pengguna menghasilkan yaw positif (>= 15°).
        final yaw = obs.headEulerAngleY;
        return yaw != null && yaw >= 15.0;

      case LivenessAction.turnRight:
        // Menoleh ke kanan pengguna menghasilkan yaw negatif (<= -15°).
        final yaw = obs.headEulerAngleY;
        return yaw != null && yaw <= -15.0;
    }
  }
}

/// Hasil evaluasi pose pendaftaran wajah 3 sudut.
class EnrollmentPoseEvaluation {
  const EnrollmentPoseEvaluation({
    required this.isCaptured,
    required this.stabilityProgress,
    required this.message,
  });

  final bool isCaptured;
  final double stabilityProgress;
  final String message;
}

/// Validator 3 sudut wajah untuk pendaftaran wajah (Lapis 2 Anti-Curang).
class EnrollmentPoseValidator {
  EnrollmentPoseValidator({
    this.requiredStableFrames = 3,
    this.minFaceWidthRatio = 0.30,
  });

  final int requiredStableFrames;
  final double minFaceWidthRatio;
  int _stableCount = 0;

  void resetStability() {
    _stableCount = 0;
  }

  EnrollmentPoseEvaluation evaluate(
    EnrollmentPose targetPose,
    FaceObservation obs,
  ) {
    if (obs.faceCount == 0) {
      _stableCount = 0;
      return const EnrollmentPoseEvaluation(
        isCaptured: false,
        stabilityProgress: 0,
        message: 'Wajah tidak terlihat. Posisikan wajah di dalam bingkai.',
      );
    }

    if (obs.faceCount > 1) {
      _stableCount = 0;
      return const EnrollmentPoseEvaluation(
        isCaptured: false,
        stabilityProgress: 0,
        message: 'Terdeteksi lebih dari 1 wajah. Pendaftaran harus sendiri.',
      );
    }

    if (obs.faceWidthRatio < minFaceWidthRatio) {
      _stableCount = 0;
      return const EnrollmentPoseEvaluation(
        isCaptured: false,
        stabilityProgress: 0,
        message: 'Dekatkan wajah kamu agar fitur wajah terbaca jelas.',
      );
    }

    final leftEye = obs.leftEyeOpenProbability ?? 1.0;
    final rightEye = obs.rightEyeOpenProbability ?? 1.0;
    if (leftEye < 0.45 || rightEye < 0.45) {
      _stableCount = 0;
      return const EnrollmentPoseEvaluation(
        isCaptured: false,
        stabilityProgress: 0,
        message: 'Buka kedua mata dengan jelas saat pengambilan sampel.',
      );
    }

    final yaw = obs.headEulerAngleY ?? 0.0;
    final tilt = (obs.headEulerAngleZ ?? 0.0).abs();
    if (tilt > 14.0) {
      _stableCount = 0;
      return const EnrollmentPoseEvaluation(
        isCaptured: false,
        stabilityProgress: 0,
        message: 'Tegakkan posisi kepala (jangan miring).',
      );
    }

    final matchesPose = switch (targetPose) {
      EnrollmentPose.center => yaw.abs() <= 8.0,
      EnrollmentPose.slightlyLeft => yaw >= 10.0 && yaw <= 26.0,
      EnrollmentPose.slightlyRight => yaw <= -10.0 && yaw >= -26.0,
    };

    if (!matchesPose) {
      _stableCount = 0;
      return EnrollmentPoseEvaluation(
        isCaptured: false,
        stabilityProgress: 0,
        message: targetPose.instruction,
      );
    }

    _stableCount++;
    final progress = (_stableCount / requiredStableFrames).clamp(0.0, 1.0);
    if (_stableCount >= requiredStableFrames) {
      _stableCount = 0;
      return const EnrollmentPoseEvaluation(
        isCaptured: true,
        stabilityProgress: 1.0,
        message: 'Sampel wajah berhasil direkam!',
      );
    }

    return EnrollmentPoseEvaluation(
      isCaptured: false,
      stabilityProgress: progress,
      message: 'Tahan posisi... ($_stableCount/$requiredStableFrames)',
    );
  }
}
