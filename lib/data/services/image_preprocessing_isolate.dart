import 'dart:isolate';
import 'dart:typed_data';
import 'dart:ui';

import 'package:image/image.dart' as img;

/// Format buffer mentah kamera yang didukung untuk pra-pemrosesan di Isolate.
enum RawFrameFormat { nv21, yuv420, bgra8888 }

/// Paket data primitif (sendable antar Dart Isolate) untuk ekstraksi tensor wajah.
class FacePreprocessRequest {
  const FacePreprocessRequest({
    required this.format,
    required this.width,
    required this.height,
    required this.rotationDegrees,
    required this.boundingBox,
    required this.planeBytes,
    required this.planeBytesPerRow,
    required this.planeBytesPerPixel,
    this.mirrorHorizontally = false,
    this.targetSize = 112,
  });

  final RawFrameFormat format;
  final int width;
  final int height;
  final int rotationDegrees;
  final Rect boundingBox;
  final List<Uint8List> planeBytes;
  final List<int> planeBytesPerRow;
  final List<int?> planeBytesPerPixel;
  final bool mirrorHorizontally;
  final int targetSize;
}

/// Mengonversi frame kamera di background [Isolate], merotasi penuh sesuai orientasi sensor,
/// melakukan crop bounding box wajah (padding 10%), resize ke 112x112, dan normalisasi `[-1, 1]`.
abstract final class ImagePreprocessingIsolate {
  static Future<List<List<List<List<double>>>>> prepareMobileFaceNetInput(
    FacePreprocessRequest request,
  ) {
    return Isolate.run(() => _processSync(request));
  }

  static List<List<List<List<double>>>> _processSync(
    FacePreprocessRequest req,
  ) {
    final decoded = switch (req.format) {
      RawFrameFormat.bgra8888 => _decodeBgra8888(req),
      RawFrameFormat.nv21 => _decodeNv21(req),
      RawFrameFormat.yuv420 => _decodeYuv420(req),
    };

    // ML Kit mengembalikan boundingBox dalam koordinat gambar SETELAH rotasi.
    var oriented = switch (req.rotationDegrees % 360) {
      90 => img.copyRotate(decoded, angle: 90),
      180 => img.copyRotate(decoded, angle: 180),
      270 => img.copyRotate(decoded, angle: 270),
      _ => decoded,
    };

    if (req.mirrorHorizontally) {
      oriented = img.flipHorizontal(oriented);
    }

    final box = req.boundingBox;
    final padX = box.width * 0.10;
    final padY = box.height * 0.10;

    final left = (box.left - padX).floor().clamp(0, oriented.width - 1);
    final top = (box.top - padY).floor().clamp(0, oriented.height - 1);
    final right = (box.right + padX).ceil().clamp(left + 1, oriented.width);
    final bottom = (box.bottom + padY).ceil().clamp(top + 1, oriented.height);

    final cropped = img.copyCrop(
      oriented,
      x: left,
      y: top,
      width: right - left,
      height: bottom - top,
    );

    final resized = img.copyResize(
      cropped,
      width: req.targetSize,
      height: req.targetSize,
      interpolation: img.Interpolation.linear,
    );

    final imageMatrix = List<List<List<double>>>.generate(req.targetSize, (y) {
      return List<List<double>>.generate(req.targetSize, (x) {
        final pixel = resized.getPixel(x, y);
        return <double>[
          (pixel.r - 127.5) / 128.0,
          (pixel.g - 127.5) / 128.0,
          (pixel.b - 127.5) / 128.0,
        ];
      }, growable: false);
    }, growable: false);

    return <List<List<List<double>>>>[imageMatrix];
  }

  static img.Image _decodeBgra8888(FacePreprocessRequest req) {
    final bytes = req.planeBytes.first;
    final rowStride = req.planeBytesPerRow.first;
    final image = img.Image(width: req.width, height: req.height);

    for (var y = 0; y < req.height; y++) {
      final rowOffset = y * rowStride;
      for (var x = 0; x < req.width; x++) {
        final idx = rowOffset + x * 4;
        if (idx + 2 >= bytes.length) continue;
        final b = bytes[idx];
        final g = bytes[idx + 1];
        final r = bytes[idx + 2];
        image.setPixelRgb(x, y, r, g, b);
      }
    }
    return image;
  }

  static img.Image _decodeNv21(FacePreprocessRequest req) {
    final bytes = req.planeBytes.first;
    final width = req.width;
    final height = req.height;
    final rowStride =
        req.planeBytesPerRow.isNotEmpty && req.planeBytesPerRow.first >= width
        ? req.planeBytesPerRow.first
        : width;
    final frameSize = rowStride * height;
    final image = img.Image(width: width, height: height);

    for (var y = 0; y < height; y++) {
      final yRow = y * rowStride;
      final uvRow = frameSize + (y >> 1) * rowStride;
      for (var x = 0; x < width; x++) {
        final yIndex = yRow + x;
        final uvIndex = uvRow + (x & ~1);
        final yp = yIndex < bytes.length ? bytes[yIndex] : 0;
        final vp = uvIndex < bytes.length ? bytes[uvIndex] : 128;
        final up = (uvIndex + 1) < bytes.length ? bytes[uvIndex + 1] : 128;
        _setYuvPixel(image, x, y, yp, up, vp);
      }
    }
    return image;
  }

  static img.Image _decodeYuv420(FacePreprocessRequest req) {
    final yPlane = req.planeBytes[0];
    final uPlane = req.planeBytes[1];
    final vPlane = req.planeBytes[2];
    final yStride = req.planeBytesPerRow[0];
    final uvStride = req.planeBytesPerRow[1];
    final uvPixelStride = req.planeBytesPerPixel[1] ?? 1;

    final image = img.Image(width: req.width, height: req.height);
    for (var y = 0; y < req.height; y++) {
      final yRow = y * yStride;
      final uvRow = (y >> 1) * uvStride;
      for (var x = 0; x < req.width; x++) {
        final yIndex = yRow + x;
        final uvIndex = uvRow + (x >> 1) * uvPixelStride;
        final yp = yIndex < yPlane.length ? yPlane[yIndex] : 0;
        final up = uvIndex < uPlane.length ? uPlane[uvIndex] : 128;
        final vp = uvIndex < vPlane.length ? vPlane[uvIndex] : 128;
        _setYuvPixel(image, x, y, yp, up, vp);
      }
    }
    return image;
  }

  static void _setYuvPixel(
    img.Image image,
    int x,
    int y,
    int yp,
    int up,
    int vp,
  ) {
    final c = yp - 16;
    final d = up - 128;
    final e = vp - 128;
    final r = ((298 * c + 409 * e + 128) >> 8).clamp(0, 255);
    final g = ((298 * c - 100 * d - 208 * e + 128) >> 8).clamp(0, 255);
    final b = ((298 * c + 516 * d + 128) >> 8).clamp(0, 255);
    image.setPixelRgb(x, y, r, g, b);
  }
}
