import 'dart:io';
import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';
import '../../../../core/utils/grading_scale.dart';
import '../../domain/entities/ocr_result_models.dart';
import 'transcript_text_parser.dart';

class _PositionedTextSegment {
  final String text;
  final Rect bounds;

  const _PositionedTextSegment({
    required this.text,
    required this.bounds,
  });

  double get centerY => bounds.top + (bounds.height / 2.0);
}

/// Production on-device OCR & PDF document extraction service.
///
/// Reconstructs multi-column university transcript tables by clustering
/// bounding boxes using both vertical overlap ratio and closest Y-center
/// distance so slightly tilted photos keep course codes, titles, marks,
/// credits, and grades on the same row.
class AcademicOcrService {
  const AcademicOcrService();

  /// Runs Google ML Kit Text Recognition on [croppedImagePath] and parses
  /// academic metadata and course marks against [scale].
  Future<OcrTranscriptExtraction> extractFromImage({
    required String originalFilePath,
    required String croppedImagePath,
    required GradingScale scale,
    String fallbackSemesterSlot = '7th Semester',
  }) async {
    final stopwatch = Stopwatch()..start();
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);

    try {
      final inputImage = InputImage.fromFilePath(croppedImagePath);
      final recognized = await recognizer.processImage(inputImage);

      final segments = <_PositionedTextSegment>[];
      for (final block in recognized.blocks) {
        for (final line in block.lines) {
          final cleaned = line.text.trim();
          if (cleaned.isNotEmpty) {
            segments.add(
              _PositionedTextSegment(
                text: cleaned,
                bounds: line.boundingBox,
              ),
            );
          }
        }
      }

      final rows = segments.isNotEmpty
          ? _clusterIntoHorizontalRows(segments)
          : recognized.text
                .split('\n')
                .map((s) => s.trim())
                .where((s) => s.isNotEmpty)
                .toList();

      stopwatch.stop();
      final lower = originalFilePath.toLowerCase();
      final mime = lower.endsWith('.png') ? 'image/png' : 'image/jpeg';

      return TranscriptTextParser.parse(
        horizontalRows: rows,
        originalFilePath: originalFilePath,
        croppedImagePath: croppedImagePath,
        mimeType: mime,
        scale: scale,
        fallbackSemesterSlot: fallbackSemesterSlot,
        processingTimeMs: stopwatch.elapsedMilliseconds,
      );
    } finally {
      await recognizer.close();
    }
  }

  /// Extracts text lines and table rows from a digital PDF grade sheet.
  Future<OcrTranscriptExtraction> extractFromPdf({
    required String pdfFilePath,
    required GradingScale scale,
    String fallbackSemesterSlot = '7th Semester',
  }) async {
    final stopwatch = Stopwatch()..start();
    final bytes = await File(pdfFilePath).readAsBytes();
    final document = PdfDocument(inputBytes: bytes);

    try {
      final extractor = PdfTextExtractor(document);
      final allRows = <String>[];

      for (var pageIdx = 0; pageIdx < document.pages.count; pageIdx++) {
        final pdfLines = extractor.extractTextLines(
          startPageIndex: pageIdx,
          endPageIndex: pageIdx,
        );
        if (pdfLines.isEmpty) continue;

        final segments = pdfLines
            .where((l) => l.text.trim().isNotEmpty)
            .map(
              (l) => _PositionedTextSegment(
                text: l.text.trim(),
                bounds: l.bounds,
              ),
            )
            .toList();

        allRows.addAll(_clusterIntoHorizontalRows(segments));
      }

      if (allRows.isEmpty) {
        final rawText = extractor.extractText();
        allRows.addAll(
          rawText
              .split(RegExp(r'\r?\n'))
              .map((s) => s.trim())
              .where((s) => s.isNotEmpty),
        );
      }

      stopwatch.stop();
      return TranscriptTextParser.parse(
        horizontalRows: allRows,
        originalFilePath: pdfFilePath,
        mimeType: 'application/pdf',
        scale: scale,
        fallbackSemesterSlot: fallbackSemesterSlot,
        processingTimeMs: stopwatch.elapsedMilliseconds,
      );
    } finally {
      document.dispose();
    }
  }

  /// Groups spatially aligned text boxes into horizontal table rows.
  ///
  /// Uses both vertical overlap (`>= 30%` of the shorter box height) and
  /// nearest bucket Y-center tolerance (`avgHeight * 0.72`) so tilted
  /// smartphone captures still keep multi-column rows intact.
  List<String> _clusterIntoHorizontalRows(
    List<_PositionedTextSegment> segments,
  ) {
    if (segments.isEmpty) return const [];

    final sortedByY = [...segments]
      ..sort((a, b) => a.centerY.compareTo(b.centerY));

    final heights =
        sortedByY
            .map((s) => s.bounds.height)
            .where((h) => h > 0)
            .toList()
          ..sort();
    final medianHeight = heights.isEmpty
        ? 16.0
        : heights[heights.length ~/ 2];
    final yTolerance = (medianHeight * 0.72).clamp(8.0, 42.0);

    final rowBuckets = <List<_PositionedTextSegment>>[];

    for (final seg in sortedByY) {
      List<_PositionedTextSegment>? bestBucket;
      var bestDistance = double.infinity;

      for (final bucket in rowBuckets) {
        final bucketMeanY =
            bucket.fold<double>(0.0, (s, e) => s + e.centerY) / bucket.length;
        final dist = (seg.centerY - bucketMeanY).abs();

        final bucketTop = bucket
            .map((e) => e.bounds.top)
            .reduce((a, b) => math.min(a, b));
        final bucketBottom = bucket
            .map((e) => e.bounds.bottom)
            .reduce((a, b) => math.max(a, b));
        final overlap =
            math.min(seg.bounds.bottom, bucketBottom) -
            math.max(seg.bounds.top, bucketTop);
        final minHeight = math.min(
          seg.bounds.height,
          bucketBottom - bucketTop,
        );
        final hasStrongOverlap =
            minHeight > 0 && (overlap / minHeight) >= 0.30;

        if ((dist <= yTolerance || hasStrongOverlap) && dist < bestDistance) {
          bestDistance = dist;
          bestBucket = bucket;
        }
      }

      if (bestBucket != null) {
        bestBucket.add(seg);
      } else {
        rowBuckets.add([seg]);
      }
    }

    // Sort rows top-to-bottom and cells left-to-right within each row.
    rowBuckets.sort((a, b) {
      final ay = a.fold<double>(0.0, (s, e) => s + e.centerY) / a.length;
      final by = b.fold<double>(0.0, (s, e) => s + e.centerY) / b.length;
      return ay.compareTo(by);
    });

    return rowBuckets.map((bucket) {
      bucket.sort((a, b) => a.bounds.left.compareTo(b.bounds.left));
      return bucket.map((e) => e.text).join('   ');
    }).toList();
  }
}

final academicOcrServiceProvider = Provider<AcademicOcrService>((ref) {
  return const AcademicOcrService();
});
