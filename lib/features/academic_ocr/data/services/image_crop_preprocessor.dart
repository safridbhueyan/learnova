import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Normalized `[0.0 .. 1.0]` crop region relative to the rotated image bounds.
class NormalizedCropBox {
  final double left;
  final double top;
  final double right;
  final double bottom;

  const NormalizedCropBox({
    this.left = 0.04,
    this.top = 0.04,
    this.right = 0.96,
    this.bottom = 0.96,
  });

  double get width => (right - left).clamp(0.05, 1.0);
  double get height => (bottom - top).clamp(0.05, 1.0);

  NormalizedCropBox copyWith({
    double? left,
    double? top,
    double? right,
    double? bottom,
  }) {
    final nextLeft = (left ?? this.left).clamp(0.0, 0.90);
    final nextTop = (top ?? this.top).clamp(0.0, 0.90);
    final nextRight = (right ?? this.right).clamp(nextLeft + 0.08, 1.0);
    final nextBottom = (bottom ?? this.bottom).clamp(nextTop + 0.08, 1.0);
    return NormalizedCropBox(
      left: nextLeft,
      top: nextTop,
      right: nextRight,
      bottom: nextBottom,
    );
  }
}

/// Real pixel-level rotation, cropping, and OCR contrast preprocessing running
/// on a background Dart [Isolate] so UI animations remain 60 FPS.
abstract final class ImageCropPreprocessor {
  /// Reads image pixel dimensions after baking EXIF orientation.
  static Future<({int width, int height})?> readOrientedDimensions(
    String imagePath,
  ) async {
    final file = File(imagePath);
    if (!file.existsSync()) return null;
    final bytes = await file.readAsBytes();

    return Isolate.run(() {
      final decoded = img.decodeImage(bytes);
      if (decoded == null) return null;
      final oriented = img.bakeOrientation(decoded);
      return (width: oriented.width, height: oriented.height);
    });
  }

  /// Rotates by `quarterTurns * 90` degrees, crops to [cropBox], upscales low-res
  /// regions, enhances document contrast for ML Kit text recognition, and writes
  /// the resulting JPEG to a temporary file.
  static Future<String> cropRotateAndEnhance({
    required String sourcePath,
    required int quarterTurns,
    required NormalizedCropBox cropBox,
  }) async {
    final sourceFile = File(sourcePath);
    if (!sourceFile.existsSync()) {
      throw FileSystemException('Source image file does not exist', sourcePath);
    }

    final inputBytes = await sourceFile.readAsBytes();
    final normalizedTurns = ((quarterTurns % 4) + 4) % 4;
    final l = cropBox.left;
    final t = cropBox.top;
    final r = cropBox.right;
    final b = cropBox.bottom;

    final Uint8List processedJpg = await Isolate.run(() {
      final decoded = img.decodeImage(inputBytes);
      if (decoded == null) {
        throw const FormatException('Unable to decode selected image file.');
      }

      var working = img.bakeOrientation(decoded);

      if (normalizedTurns != 0) {
        working = img.copyRotate(working, angle: normalizedTurns * 90);
      }

      final cropX = (l * working.width).round().clamp(0, working.width - 1);
      final cropY = (t * working.height).round().clamp(0, working.height - 1);
      final cropW = ((r - l) * working.width)
          .round()
          .clamp(1, working.width - cropX);
      final cropH = ((b - t) * working.height)
          .round()
          .clamp(1, working.height - cropY);

      working = img.copyCrop(
        working,
        x: cropX,
        y: cropY,
        width: cropW,
        height: cropH,
      );

      // Optimize image resolution into the sweet spot for ML Kit OCR accuracy & speed.
      // Upscale small document crops so `+`/`-` grade modifiers and decimal points stay crisp.
      if (working.width < 1500) {
        final scale = (1600 / working.width).clamp(1.0, 3.0);
        working = img.copyResize(
          working,
          width: (working.width * scale).round(),
          interpolation: img.Interpolation.cubic,
        );
      } else if (working.width > 2400) {
        working = img.copyResize(
          working,
          width: 2400,
          interpolation: img.Interpolation.linear,
        );
      }

      // Contrast & subtle brightness normalization helps photographed transcripts under shadows.
      working = img.adjustColor(
        working,
        contrast: 1.22,
        brightness: 1.04,
      );

      return img.encodeJpg(working, quality: 95);
    });

    final tempDir = await getTemporaryDirectory();
    final outputName =
        'learnova_ocr_${DateTime.now().millisecondsSinceEpoch}.jpg';
    final outPath = p.join(tempDir.path, outputName);
    final outFile = File(outPath);
    await outFile.writeAsBytes(processedJpg, flush: true);
    return outPath;
  }
}
