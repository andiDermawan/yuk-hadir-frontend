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
  bool get isMockMode => _authRepository.isMockMode;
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
    _guidanceMessage = _authRepository.isMockMode
        ? 'Kamera tidak tersedia. Kamu dapat menggunakan simulasi demo di bawah.'
        : reason;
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

      if (evaluation.isCaptured && detected.preprocessRequest != null) {
        final embedding = await _faceRecognizerService.extractEmbedding(
          detected.preprocessRequest!,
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

  /// Khusus mode demo saat menjalankan aplikasi di emulator/desktop tanpa kamera.
  Future<void> captureSimulatedSampleForDemo() async {
    if (!isMockMode || _stage != EnrollmentStage.scanning) return;
    final demoSeed = 42 + _capturedEmbeddings.length;
    _capturedEmbeddings.add(
      _faceRecognizerService.generateDemoEmbedding(
        seed: 42,
        jitter: 0.015 + (demoSeed % 3) * 0.005,
      ),
    );
    _poseIndex++;
    if (_capturedEmbeddings.length >= poses.length) {
      await _submitEnrollment();
    } else {
      _guidanceMessage = currentPose.instruction;
      notifyListeners();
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

  Future<void> _stopStreamSafely() async {
    final controller = _cameraController;
    if (controller != null && controller.value.isStreamingImages) {
      try {
        await controller.stopImageStream();
      } catch (_) {}
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    _stopStreamSafely();
    _cameraController?.dispose();
    _faceDetectorService.dispose();
    super.dispose();
  }
}
