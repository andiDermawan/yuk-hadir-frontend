import 'dart:io';
import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

import '../../domain/logic/liveness_challenge_engine.dart';
import 'image_preprocessing_isolate.dart';

/// Hasil analisis satu frame kamera oleh Google ML Kit Face Detection.
class DetectedFaceFrame {
  const DetectedFaceFrame({
    required this.observation,
    required this.primaryFaceBoundingBox,
    required this.preprocessRequest,
  });

  final FaceObservation observation;
  final Rect? primaryFaceBoundingBox;
  final FacePreprocessRequest? preprocessRequest;
}

/// Wrapper Google ML Kit Face Detection + konverter frame kamera ke [InputImage].
class FaceDetectorService {
  FaceDetectorService()
    : _detector = FaceDetector(
        options: FaceDetectorOptions(
          performanceMode: FaceDetectorMode.accurate,
          enableClassification: true,
          enableLandmarks: true,
          enableTracking: true,
          minFaceSize: 0.20,
        ),
      );

  final FaceDetector _detector;
  bool _isClosed = false;

  static const Map<DeviceOrientation, int> _orientations =
      <DeviceOrientation, int>{
        DeviceOrientation.portraitUp: 0,
        DeviceOrientation.landscapeLeft: 90,
        DeviceOrientation.portraitDown: 180,
        DeviceOrientation.landscapeRight: 270,
      };

  /// Mendeteksi wajah dari stream [CameraImage] dan menyiapkan payload Isolate jika tepat 1 wajah.
  Future<DetectedFaceFrame> processCameraImage({
    required CameraImage image,
    required CameraDescription camera,
    required DeviceOrientation deviceOrientation,
  }) async {
    if (_isClosed) {
      throw StateError('FaceDetectorService sudah ditutup');
    }

    final rotation = _resolveRotation(camera, deviceOrientation);
    if (rotation == null) {
      return const DetectedFaceFrame(
        observation: FaceObservation(faceCount: 0, faceWidthRatio: 0),
        primaryFaceBoundingBox: null,
        preprocessRequest: null,
      );
    }
    final inputImage = _buildInputImage(image, rotation);
    if (inputImage == null) {
      return const DetectedFaceFrame(
        observation: FaceObservation(faceCount: 0, faceWidthRatio: 0),
        primaryFaceBoundingBox: null,
        preprocessRequest: null,
      );
    }

    final faces = await _detector.processImage(inputImage);
    if (faces.isEmpty) {
      return const DetectedFaceFrame(
        observation: FaceObservation(faceCount: 0, faceWidthRatio: 0),
        primaryFaceBoundingBox: null,
        preprocessRequest: null,
      );
    }

    if (faces.length > 1) {
      return DetectedFaceFrame(
        observation: FaceObservation(
          faceCount: faces.length,
          faceWidthRatio: 0.4,
        ),
        primaryFaceBoundingBox: null,
        preprocessRequest: null,
      );
    }

    final face = faces.first;
    final rotatedWidth =
        (rotation == InputImageRotation.rotation90deg ||
            rotation == InputImageRotation.rotation270deg)
        ? image.height.toDouble()
        : image.width.toDouble();
    final faceWidthRatio = rotatedWidth > 0
        ? (face.boundingBox.width / rotatedWidth).clamp(0.0, 1.0)
        : 0.0;

    final rawFormat = _resolveRawFormat(image);
    final preprocessReq = rawFormat == null
        ? null
        : FacePreprocessRequest(
            format: rawFormat,
            width: image.width,
            height: image.height,
            rotationDegrees: Platform.isIOS ? 0 : rotation.rawValue,
            boundingBox: face.boundingBox,
            planeBytes: image.planes
                .map((p) => Uint8List.fromList(p.bytes))
                .toList(growable: false),
            planeBytesPerRow: image.planes
                .map((p) => p.bytesPerRow)
                .toList(growable: false),
            planeBytesPerPixel: image.planes
                .map((p) => p.bytesPerPixel)
                .toList(growable: false),
            mirrorHorizontally: false,
          );

    return DetectedFaceFrame(
      observation: FaceObservation(
        faceCount: 1,
        faceWidthRatio: faceWidthRatio,
        trackingId: face.trackingId,
        headEulerAngleY: face.headEulerAngleY,
        headEulerAngleZ: face.headEulerAngleZ,
        leftEyeOpenProbability: face.leftEyeOpenProbability,
        rightEyeOpenProbability: face.rightEyeOpenProbability,
        smilingProbability: face.smilingProbability,
      ),
      primaryFaceBoundingBox: face.boundingBox,
      preprocessRequest: preprocessReq,
    );
  }

  InputImageRotation? _resolveRotation(
    CameraDescription camera,
    DeviceOrientation deviceOrientation,
  ) {
    final sensorOrientation = camera.sensorOrientation;
    if (Platform.isIOS) {
      return InputImageRotationValue.fromRawValue(sensorOrientation);
    }
    var rotationCompensation = _orientations[deviceOrientation];
    if (rotationCompensation == null) return null;

    if (camera.lensDirection == CameraLensDirection.front) {
      rotationCompensation = (sensorOrientation + rotationCompensation) % 360;
    } else {
      rotationCompensation =
          (sensorOrientation - rotationCompensation + 360) % 360;
    }
    return InputImageRotationValue.fromRawValue(rotationCompensation);
  }

  InputImage? _buildInputImage(CameraImage image, InputImageRotation rotation) {
    final format = InputImageFormatValue.fromRawValue(image.format.raw as int);
    if (format == null) return null;

    if (Platform.isAndroid &&
        format != InputImageFormat.nv21 &&
        format != InputImageFormat.yuv_420_888) {
      return null;
    }
    if (Platform.isIOS && format != InputImageFormat.bgra8888) {
      return null;
    }
    if (image.planes.isEmpty) return null;

    final bytes = image.planes.length == 1
        ? image.planes.first.bytes
        : _concatenatePlanes(image.planes);

    return InputImage.fromBytes(
      bytes: bytes,
      metadata: InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: rotation,
        format: format,
        bytesPerRow: image.planes.first.bytesPerRow,
      ),
    );
  }

  RawFrameFormat? _resolveRawFormat(CameraImage image) {
    if (Platform.isIOS) return RawFrameFormat.bgra8888;
    if (image.format.group == ImageFormatGroup.nv21 ||
        image.planes.length == 1) {
      return RawFrameFormat.nv21;
    }
    if (image.planes.length >= 3) {
      return RawFrameFormat.yuv420;
    }
    return null;
  }

  Uint8List _concatenatePlanes(List<Plane> planes) {
    final builder = BytesBuilder(copy: false);
    for (final plane in planes) {
      builder.add(plane.bytes);
    }
    return builder.takeBytes();
  }

  Future<void> dispose() async {
    if (_isClosed) return;
    _isClosed = true;
    try {
      await _detector.close();
    } catch (_) {}
  }
}
