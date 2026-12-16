import 'dart:async';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../data/models/api_exception.dart';
import '../data/repositories/auth_repository.dart';
import '../data/services/face_detector_service.dart';
import '../data/services/face_recognizer_service.dart';
import '../domain/logic/biometric_math.dart';
import '../domain/logic/liveness_challenge_engine.dart';
import '../domain/models/user.dart';

enum EnrollmentStage {
  initializingCamera,
  scanning,
  uploading,
  completed,
  error,
}

/// ViewModel pendaftaran wajah 3 sudut (Hadap Lurus, Serong Kiri, Serong Kanan).
class FaceEnrollmentViewModel extends ChangeNotifier {
  FaceEnrollmentViewModel({
    required this._authRepository,
    required this._faceDetectorService,
    required this._faceRecognizerService,
  });

  final AuthRepository _authRepository;
  final FaceDetectorService _faceDetectorService;
  final FaceRecognizerService _faceRecognizerService;
  final EnrollmentPoseValidator _poseValidator = EnrollmentPoseValidator();

  final List<EnrollmentPose> poses = EnrollmentPose.values;
  final List<List<double>> _capturedEmbeddings = <List<double>>[];

  CameraController? _cameraController;
  CameraDescription? _frontCamera;
  EnrollmentStage _stage = EnrollmentStage.initializingCamera;
  int _poseIndex = 0;
  double _stabilityProgress = 0;
  String _guidanceMessage = 'Menyiapkan kamera depan & model wajah...';
  String? _errorMessage;
  bool _cameraUnavailable = false;
  bool _isProcessingFrame = false;
  bool _isDisposed = false;

  CameraController? get cameraController => _cameraController;
  EnrollmentStage get stage => _stage;
  EnrollmentPose get currentPose =>
      poses[_poseIndex.clamp(0, poses.length - 1)];
  int get capturedSampleCount => _capturedEmbeddings.length;
  double get stabilityProgress => _stabilityProgress;
  String get guidanceMessage => _guidanceMessage;
  String? get errorMessage => _errorMessage;
  bool get cameraUnavailable => _cameraUnavailable;
  User? get currentUser => _authRepository.currentUser;

  Future<void> initialize() async {
    _stage = EnrollmentStage.initializingCamera;
    _guidanceMessage = 'Memuat model biometrik & kamera depan...';
    _errorMessage = null;
    notifyListeners();

    try {
      await _faceRecognizerService.initialize();
    } catch (_) {
      // Model TFLite tetap diinisialisasi ulang atau pakai fallback jika platform test.
    }

    if (!(Platform.isAndroid || Platform.isIOS)) {
      _handleCameraUnavailable(
        'Kamera depan aktif pada perangkat Android/iOS.',
      );
      return;
    }

    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        _handleCameraUnavailable('Kamera tidak tersedia pada perangkat ini.');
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
      _stage = EnrollmentStage.scanning;
      _guidanceMessage = currentPose.instruction;
      notifyListeners();

      await controller.startImageStream(_onCameraFrame);
    } on MissingPluginException {
      _handleCameraUnavailable(
        'Plugin kamera tidak aktif pada lingkungan ini.',
      );
    } catch (e) {
      _handleCameraUnavailable('Tidak dapat membuka kamera depan: $e');
    }
  }

  void _handleCameraUnavailable(String reason) {
    _cameraUnavailable = true;
    _stage = EnrollmentStage.scanning;
    _errorMessage = reason;
    _guidanceMessage =
        'Kamera tidak tersedia pada perangkat ini. Pastikan izin kamera telah diberikan.';
    notifyListeners();
  }

  Future<void> _onCameraFrame(CameraImage image) async {
    if (_isDisposed ||
        _isProcessingFrame ||
        _stage != EnrollmentStage.scanning ||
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
      if (_isDisposed || _stage != EnrollmentStage.scanning) return;

      final evaluation = _poseValidator.evaluate(
        currentPose,
        detected.observation,
      );
      _stabilityProgress = evaluation.stabilityProgress;
      _guidanceMessage = evaluation.message;

      if (evaluation.isCaptured &&
          detected.primaryFaceBoundingBox != null &&
          detected.rotation != null) {
        final request = _faceDetectorService.createPreprocessRequest(
          image: image,
          boundingBox: detected.primaryFaceBoundingBox!,
          rotation: detected.rotation!,
        );
        if (request == null) return;
        final embedding = await _faceRecognizerService.extractEmbedding(
          request,
        );
        _capturedEmbeddings.add(embedding);
        _poseIndex++;
        _stabilityProgress = 0;

        if (_capturedEmbeddings.length >= poses.length) {
          await _submitEnrollment();
          return;
        } else {
          _guidanceMessage = currentPose.instruction;
        }
      }
      notifyListeners();
    } catch (e) {
      _guidanceMessage = 'Memproses frame wajah...';
      notifyListeners();
    } finally {
      _isProcessingFrame = false;
    }
  }

  Future<void> _submitEnrollment() async {
    _stage = EnrollmentStage.uploading;
    _guidanceMessage =
        'Menghitung centroid embedding & mengunci profil wajah di server...';
    _errorMessage = null;
    notifyListeners();

    await _stopStreamSafely();

    try {
      final centroid = BiometricMath.computeCentroidEmbedding(
        _capturedEmbeddings,
      );
      await _authRepository.enrollFace(
        centroidEmbedding: centroid,
        sampleCount: _capturedEmbeddings.length,
      );
      _stage = EnrollmentStage.completed;
      _guidanceMessage =
          'Pendaftaran wajah berhasil! Profil wajah kamu kini terkunci aman.';
      notifyListeners();
    } on ApiException catch (e) {
      _stage = EnrollmentStage.error;
      _errorMessage = e.message;
      notifyListeners();
    } catch (e) {
      _stage = EnrollmentStage.error;
      _errorMessage = 'Gagal menyimpan data wajah: $e';
      notifyListeners();
    }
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
        _stage != EnrollmentStage.scanning ||
        _cameraUnavailable ||
        _cameraController != null ||
        !(Platform.isAndroid || Platform.isIOS)) {
      return;
    }
    await initialize();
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
