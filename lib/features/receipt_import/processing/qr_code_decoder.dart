import 'dart:isolate';
import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:opencv_dart/opencv_dart.dart' as cv4;

/// How a camera frame is prepared before searching for a QR code.
///
/// None of the variants finds every code, so the scanner cycles through them.
enum QrCodePreprocessing {
  none,

  /// Reduces noise and the moiré pattern caused by filming a display.
  blur,

  /// For light codes on a dark background, e.g. on displays in dark mode.
  invert,
}

/// Searches for a QR code without blocking the UI.
///
/// Returns the content of the code or `null` if none could be decoded.
Future<String?> decodeQrCode(
  CameraImage image, {
  QrCodePreprocessing preprocessing = QrCodePreprocessing.none,
}) async {
  final luminance = _luminanceOf(image);
  if (luminance == null) return null;
  return decodeQrCodeFromLuminance(
    luminance,
    width: image.width,
    height: image.height,
    preprocessing: preprocessing,
  );
}

Future<String?> decodeQrCodeFromLuminance(
  Uint8List luminance, {
  required int width,
  required int height,
  QrCodePreprocessing preprocessing = QrCodePreprocessing.none,
}) {
  return Isolate.run(() => _decode(luminance, width, height, preprocessing));
}

String? _decode(
  Uint8List luminance,
  int width,
  int height,
  QrCodePreprocessing preprocessing,
) {
  final mat = cv4.Mat.fromList(height, width, cv4.MatType.CV_8UC1, luminance);
  final detector = cv4.QRCodeDetector.empty();
  try {
    switch (preprocessing) {
      case QrCodePreprocessing.none:
        break;
      case QrCodePreprocessing.blur:
        cv4.medianBlur(mat, 3, dst: mat);
      case QrCodePreprocessing.invert:
        cv4.bitwiseNOT(mat, dst: mat);
    }
    final (content, points, straightCode) = detector.detectAndDecode(mat);
    points.dispose();
    straightCode.dispose();
    return content.isEmpty ? null : content;
  } on Exception {
    // Thrown by OpenCV for incomplete codes and if the content is not text.
    return null;
  } finally {
    detector.dispose();
    mat.dispose();
  }
}

Uint8List? _luminanceOf(CameraImage image) {
  final plane = image.planes.first;
  return switch (image.format.group) {
    ImageFormatGroup.nv21 => extractChannel(
      plane.bytes,
      width: image.width,
      height: image.height,
      bytesPerRow: image.width,
    ),
    ImageFormatGroup.yuv420 => extractChannel(
      plane.bytes,
      width: image.width,
      height: image.height,
      bytesPerRow: plane.bytesPerRow,
      bytesPerPixel: plane.bytesPerPixel ?? 1,
    ),
    // The green channel is a sufficient approximation for black and white.
    ImageFormatGroup.bgra8888 => extractChannel(
      plane.bytes,
      width: image.width,
      height: image.height,
      bytesPerRow: plane.bytesPerRow,
      bytesPerPixel: 4,
      offset: 1,
    ),
    _ => null,
  };
}

/// Copies a single channel of an image into a tightly packed buffer.
Uint8List extractChannel(
  Uint8List bytes, {
  required int width,
  required int height,
  required int bytesPerRow,
  int bytesPerPixel = 1,
  int offset = 0,
}) {
  if (bytesPerPixel == 1 && bytesPerRow == width) {
    return bytes.sublist(offset, offset + width * height);
  }
  final result = Uint8List(width * height);
  var target = 0;
  for (var y = 0; y < height; y++) {
    var source = y * bytesPerRow + offset;
    for (var x = 0; x < width; x++) {
      result[target++] = bytes[source];
      source += bytesPerPixel;
    }
  }
  return result;
}
