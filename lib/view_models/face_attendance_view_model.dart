import 'dart:async';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../app/app_config.dart';
import '../data/models/api_exception.dart';
import '../data/repositories/attendance_repository.dart';
import '../data/repositories/auth_repository.dart';
import '../data/services/face_detector_service.dart';
import '../data/services/face_recognizer_service.dart';
import '../data/services/image_preprocessing_isolate.dart';
import '../data/services/location_service.dart';
import '../data/services/server_time_service.dart';
import '../domain/logic/geofence_validator.dart';
import '../domain/logic/liveness_challenge_engine.dart';
import '../domain/models/attendance_record.dart';
import '../domain/models/attendance_session.dart';
import '../domain/models/security_status.dart';

enum FaceAttendanceStage {
  checkingPrerequisites,
  scanningLiveness,
  submitting,
  success,
  failed,
}

/// ViewModel kamera presensi: Cek Keamanan -> Token Challenge 60s -> Liveness 2 Aksi -> TFLite -> Submit.
class FaceAttendanceViewModel extends ChangeNotifier {
  FaceAttendanceViewModel({
    required this.schedule,
    required this._authRepository,
    required this._attendanceRepository,
    required this._locationService,
    required this._serverTimeService,
    required this._faceDetectorService,
    required this._faceRecognizerService,
  }) : _livenessEngine = LivenessChallengeEngine(
         timeout: AppConfig.livenessTimeout,
       );

  final TodayClassSchedule schedule;
  final AuthRepository _authRepository;
  final AttendanceRepository _attendanceRepository;
  final LocationService _locationService;
  final ServerTimeService _serverTimeService;
  final FaceDetectorService _faceDetectorService;
  final FaceRecognizerService _faceRecognizerService;
  final LivenessChallengeEngine _livenessEngine;

  CameraController? _cameraController;
  CameraDescription? _frontCamera;
  FaceAttendanceStage _stage = FaceAttendanceStage.checkingPrerequisites;
  String _statusMessage = 'Memeriksa keamanan perangkat & lokasi kampus...';
  String? _warningMessage;
  String? _errorMessage;
  double? _lastSimilarityScore;
  AttendanceRecord? _submittedRecord;

  LocationSnapshot? _verifiedLocation;
  LocationEvaluation? _locationEvaluation;
  bool _isLocationFailure = false;
  SessionChallenge? _challenge;
  int _livenessCompleted = 0;
  int _livenessTotal = 2;
  bool _cameraUnavailable = false;
  bool _isProcessingFrame = false;
  bool _isDisposed = false;

  CameraController? get cameraController => _cameraController;
  FaceAttendanceStage get stage => _stage;
  String get statusMessage => _statusMessage;
  String? get warningMessage => _warningMessage;
  String? get errorMessage => _errorMessage;
  double? get lastSimilarityScore => _lastSimilarityScore;
  AttendanceRecord? get submittedRecord => _submittedRecord;
  LocationEvaluation? get locationEvaluation => _locationEvaluation;
  bool get isLocationFailure => _isLocationFailure;
  int get livenessCompleted => _livenessCompleted;
  int get livenessTotal => _livenessTotal;
  int get remainingSeconds => _livenessEngine.remainingSecondsAt(DateTime.now());
  bool get cameraUnavailable => _cameraUnavailable;

  Future<void> initialize() async {
    _stage = FaceAttendanceStage.checkingPrerequisites;
    _errorMessage = null;
    _warningMessage = null;
    _isLocationFailure = false;
    _locationEvaluation = null;
    _statusMessage = 'Memverifikasi integritas perangkat, GPS, & sesi kelas...';
    notifyListeners();

    final session = schedule.session;
    if (session == null ||
        !session.isAcceptingAttendanceAt(_serverTimeService.nowUtc)) {
      _fail('Sesi presensi kelas belum dibuka atau sudah ditutup oleh dosen.');
      return;
    }

    final enrolledEmbedding = _authRepository.cachedFaceEmbedding;
    if (enrolledEmbedding == null || enrolledEmbedding.isEmpty) {
      _fail(
        'Data wajah belum terdaftar. Lakukan pendaftaran wajah terlebih dahulu.',
      );
      return;
    }

    try {
      final deviceSecurity = await _authRepository.evaluateDeviceSecurity();
      final location = await _locationService.getCurrentLocation(
        referenceCampus: session.location,
      );
      final evaluation = GeofenceValidator.evaluateLocation(
        location: location,
        targetLocation: session.location,
        deviceSecurity: deviceSecurity,
        maxAllowedAccuracyMeters: AppConfig.maxGpsAccuracyMeters,
      );
      _locationEvaluation = evaluation;
      if (!evaluation.isValid) {
        _isLocationFailure = true;
        _fail(evaluation.message);
        return;
      }
      _verifiedLocation = location;

      _challenge = await _attendanceRepository.requestSessionChallenge(
        session.id,
      );
    } on ApiException catch (e) {
      _fail(e.message);
      return;
    } on LocationServiceException catch (e) {
      _isLocationFailure = true;
      _fail(e.message);
      return;
    } catch (e) {
      _fail('Gagal memverifikasi prasyarat presensi: $e');
      return;
    }

    try {
      await _faceRecognizerService.initialize();
    } catch (_) {}

    _livenessEngine.reset();
    _livenessCompleted = 0;
    _livenessTotal = _livenessEngine.actions.length;

    await _startFrontCamera();
  }

  Future<void> _startFrontCamera() async {
    if (!(Platform.isAndroid || Platform.isIOS)) {
      _handleCameraUnavailable(
        'Kamera depan aktif pada perangkat Android/iOS.',
      );
      return;
    }

    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        _handleCameraUnavailable('Kamera depan tidak ditemukan.');
        return;
      }
      _frontCamera = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );

      final controller = CameraController(
        _frontCamera!,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: Platform.isAndroid
            ? ImageFormatGroup.nv21
            : ImageFormatGroup.bgra8888,
      );
      await controller.initialize();
      if (_isDisposed) {
        await controller.dispose();
        return;
      }
      _cameraController = controller;
      _stage = FaceAttendanceStage.scanningLiveness;
      _statusMessage = _livenessEngine.actions.first.instruction;
      notifyListeners();

      await controller.startImageStream(_onCameraFrame);
    } on MissingPluginException {
      _handleCameraUnavailable(
        'Plugin kamera tidak tersedia di lingkungan ini.',
      );
    } catch (e) {
      _handleCameraUnavailable('Gagal membuka kamera depan: $e');
    }
  }

  void _handleCameraUnavailable(String reason) {
    _cameraUnavailable = true;
    _stage = FaceAttendanceStage.scanningLiveness;
    _warningMessage = reason;
    _statusMessage =
        'Kamera tidak tersedia pada perangkat ini. Pastikan izin kamera telah diberikan.';
    notifyListeners();
  }

  Future<void> _onCameraFrame(CameraImage image) async {
    if (_isDisposed ||
        _isProcessingFrame ||
        _stage != FaceAttendanceStage.scanningLiveness ||
        _frontCamera == null) {
      return;
    }

    _isProcessingFrame = true;
    try {
      final detected = await _faceDetectorService.processCameraImage(
        image: image,
        camera: _frontCamera!,
        deviceOrientation:
            _cameraController?.value.deviceOrientation ??
            DeviceOrientation.portraitUp,
      );
      if (_isDisposed || _stage != FaceAttendanceStage.scanningLiveness) {
        return;
      }

      final step = _livenessEngine.processObservation(
        detected.observation,
        now: DateTime.now(),
      );
      _livenessCompleted = step.completedCount;
      _livenessTotal = step.totalCount;
      _statusMessage = step.instruction;
      _warningMessage = step.warningMessage;

      if (step.isAllPassed &&
          detected.primaryFaceBoundingBox != null &&
          detected.rotation != null) {
        final request = _faceDetectorService.createPreprocessRequest(
          image: image,
          boundingBox: detected.primaryFaceBoundingBox!,
          rotation: detected.rotation!,
        );
        if (request == null) return;
        await _verifyAndSubmit(request);
        return;
      }
      notifyListeners();
    } catch (_) {
      // Lewati frame bermasalah dan lanjutkan stream berikutnya.
    } finally {
      _isProcessingFrame = false;
    }
  }

  Future<void> _verifyAndSubmit(FacePreprocessRequest request) async {
    _stage = FaceAttendanceStage.submitting;
    _statusMessage = 'Mencocokkan wajah dengan MobileFaceNet (TFLite)...';
    _warningMessage = null;
    notifyListeners();

    await _stopStreamSafely();

    try {
      final candidateEmbedding = await _faceRecognizerService.extractEmbedding(
        request,
      );
      await _submitWithCandidateEmbedding(candidateEmbedding);
    } catch (e) {
      _fail('Gagal mengekstrak fitur wajah: $e');
    }
  }

  Future<void> _submitWithCandidateEmbedding(
    List<double> candidateEmbedding,
  ) async {
    final enrolled = _authRepository.cachedFaceEmbedding!;
    final similarity = _faceRecognizerService.verifySimilarity(
      candidateEmbedding: candidateEmbedding,
      enrolledEmbedding: enrolled,
    );
    _lastSimilarityScore = similarity;

    if (similarity < AppConfig.faceSimilarityThreshold) {
      _fail(
        'Wajah tidak cocok (Skor ${(similarity * 100).toStringAsFixed(1)}%, minimal ${(AppConfig.faceSimilarityThreshold * 100).toStringAsFixed(0)}%).',
      );
      return;
    }

    final location = _verifiedLocation;
    final challenge = _challenge;
    final session = schedule.session;
    if (location == null || challenge == null || session == null) {
      _fail('Data sesi atau lokasi tidak lengkap.');
      return;
    }

    try {
      final result = await _attendanceRepository.attendSession(
        sessionId: session.id,
        challengeToken: challenge.challengeToken,
        similarityScore: similarity,
        livenessPassed: true,
        livenessActions: _livenessEngine.actions
            .map((e) => e.apiValue)
            .toList(growable: false),
        latitude: location.latitude,
        longitude: location.longitude,
        accuracyMeters: location.accuracyMeters,
        isMockLocation: location.isMocked,
      );
      _submittedRecord = result.record;
      _stage = FaceAttendanceStage.success;
      _statusMessage = 'Presensi berhasil dicatat!';
      notifyListeners();
    } on ApiException catch (e) {
      _fail(e.message);
    } catch (e) {
      _fail('Gagal mengirim presensi ke server: $e');
    }
  }

  void _fail(String message) {
    _stopStreamSafely();
    _stage = FaceAttendanceStage.failed;
    _errorMessage = message;
    _statusMessage = message;
    notifyListeners();
  }

  /// Menghentikan sementara stream kamera saat aplikasi ke background.
  Future<void> pauseCamera() async {
    final controller = _cameraController;
    _cameraController = null;
    await _disposeControllerSafely(controller);
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  /// Membuka kembali kamera depan saat aplikasi kembali aktif.
  Future<void> resumeCamera() async {
    if (_isDisposed ||
        _stage != FaceAttendanceStage.scanningLiveness ||
        _cameraUnavailable ||
        _cameraController != null ||
        !(Platform.isAndroid || Platform.isIOS)) {
      return;
    }
    await _startFrontCamera();
  }

  Future<void> _stopStreamSafely() async {
    final controller = _cameraController;
    if (controller != null && controller.value.isStreamingImages) {
      try {
        await controller.stopImageStream();
      } catch (_) {}
    }
  }

  Future<void> _disposeControllerSafely(CameraController? controller) async {
    if (controller == null) return;
    if (controller.value.isStreamingImages) {
      try {
        await controller.stopImageStream();
      } catch (_) {}
    }
    try {
      await controller.dispose();
    } catch (_) {}
  }

  Future<void> _releaseAll(CameraController? controller) async {
    await _disposeControllerSafely(controller);
    await _faceDetectorService.dispose();
  }

  @override
  void dispose() {
    _isDisposed = true;
    final controller = _cameraController;
    _cameraController = null;
    unawaited(_releaseAll(controller));
    super.dispose();
  }
}
