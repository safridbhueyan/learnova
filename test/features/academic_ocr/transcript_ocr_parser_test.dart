import 'package:flutter_test/flutter_test.dart';
import 'package:learnova/core/utils/grading_scale.dart';
import 'package:learnova/features/academic_ocr/data/services/image_crop_preprocessor.dart';
import 'package:learnova/features/academic_ocr/data/services/transcript_text_parser.dart';

void main() {
  group('TranscriptTextParser real multi-format marksheet OCR extraction', () {
    test('extracts university, semester, course codes, titles, credits, grades, and SGPA', () {
      const sampleRows = [
        'University of Information Technology and Sciences',
        'Official Grade Sheet - 7th Semester (Spring 2026)',
        'Course Code   Course Title   Credit   Marks   Grade   GP',
        'CSE 301   Data Structures and Algorithms   3.0   88   A+   4.00',
        'CSE-305   Database Management Systems   3   76.5   A   3.75',
        'CSE 3O9   Artificial Intelligence & Neural Nets   3.0   68   B+   3.25',
        'MAT-201   Linear Algebra & Probability   3   71   A-   3.50',
        'SGPA: 3.63',
      ];

      final extraction = TranscriptTextParser.parse(
        horizontalRows: sampleRows,
        originalFilePath: '/tmp/transcript.jpg',
        mimeType: 'image/jpeg',
        scale: GradingScale.ugcStandard4,
      );

      expect(extraction.detectedUniversity, contains('UITS'));
      expect(extraction.mappedSemesterSlot, '7th Semester');
      expect(extraction.courses.length, 4);

      // Verifies OCR digit normalization ('CSE 3O9' -> 'CSE-309')
      expect(extraction.courses[2].courseCode, 'CSE-309');
      expect(extraction.courses[2].subjectDomain, 'ai_ml');
      expect(extraction.courses[2].letterGrade, 'B+');
      expect(extraction.courses[2].gradePoint, 3.25);

      expect(
        extraction.calculateVerifiedGpa(GradingScale.ugcStandard4),
        3.63,
      );
    });

    test('selects Total Marks rather than Midterm on multi-column marksheets', () {
      const rows = [
        'CSE-701   Mobile Application Development   3   27.5   46.0   19.0   92.5   A+   4.00',
        'CSE-702   Cloud Computing   3   24   40   16   80   A*   4.O0',
      ];

      final extraction = TranscriptTextParser.parse(
        horizontalRows: rows,
        originalFilePath: '/tmp/detailed.jpg',
        mimeType: 'image/jpeg',
        scale: GradingScale.ugcStandard4,
      );

      expect(extraction.courses.length, 2);
      expect(extraction.courses[0].marksObtained, 92.5);
      expect(extraction.courses[0].letterGrade, 'A+');
      expect(extraction.courses[1].marksObtained, 80.0);
      expect(extraction.courses[1].letterGrade, 'A+');
      expect(extraction.courses[1].gradePoint, 4.00);
    });

    test('does not mistake C in "C Programming" for letter grade C', () {
      const rows = [
        'CSE-101   C Programming   3.0   85',
      ];

      final extraction = TranscriptTextParser.parse(
        horizontalRows: rows,
        originalFilePath: '/tmp/c_prog.jpg',
        mimeType: 'image/jpeg',
        scale: GradingScale.ugcStandard4,
      );

      expect(extraction.courses.length, 1);
      expect(extraction.courses.first.letterGrade, 'A+');
      expect(extraction.courses.first.gradePoint, 4.00);
      expect(extraction.courses.first.marksObtained, 85.0);
    });

    test('merges wrapped course titles containing digits like "Calculus 1"', () {
      const rows = [
        'MAT-101   Calculus 1',
        '3.0   77   A   3,75',
      ];

      final extraction = TranscriptTextParser.parse(
        horizontalRows: rows,
        originalFilePath: '/tmp/wrapped.jpg',
        mimeType: 'image/jpeg',
        scale: GradingScale.ugcStandard4,
      );

      expect(extraction.courses.length, 1);
      expect(extraction.courses.first.courseCode, 'MAT-101');
      expect(extraction.courses.first.letterGrade, 'A');
      expect(extraction.courses.first.gradePoint, 3.75);
      expect(extraction.courses.first.marksObtained, 77.0);
    });

    test('extracts both coded and code-less rows from the same transcript', () {
      const rows = [
        'CSE-301   Software Engineering   3.0   82   A+   4.00',
        'Computer Networks Lab   74   A-',
        'CSE 0613 1201   Structured Programming   3.0   78   A   3.75',
      ];

      final extraction = TranscriptTextParser.parse(
        horizontalRows: rows,
        originalFilePath: '/tmp/mixed.jpg',
        mimeType: 'image/jpeg',
        scale: GradingScale.ugcStandard4,
      );

      expect(extraction.courses.length, 3);
      expect(extraction.courses.map((c) => c.courseCode), contains('CSE-0613-1201'));
      expect(extraction.courses.map((c) => c.courseTitle), contains('Computer Networks Lab'));
    });

    test('infers letter grade from numeric marks when letter token is occluded and flags uncertainty', () {
      const rows = [
        'Level 3 Term 2',
        'CSE-311   Operating Systems & Cloud   3.0   84.0',
      ];

      final extraction = TranscriptTextParser.parse(
        horizontalRows: rows,
        originalFilePath: '/tmp/scan.png',
        mimeType: 'image/png',
        scale: GradingScale.ugcStandard4,
      );

      expect(extraction.mappedSemesterSlot, '6th Semester');
      expect(extraction.courses.length, 1);
      expect(extraction.courses.first.letterGrade, 'A+');
      expect(extraction.courses.first.gradePoint, 4.00);
      expect(extraction.courses.first.needsReview, isTrue);
      expect(
        extraction.courses.first.uncertainFields,
        contains('letter_grade'),
      );
    });

    test('never inserts fake courses when scanning an image with zero recognizable grades', () {
      const nonTranscriptRows = [
        'Android Emulator Virtual Room Scene',
        'Coffee Table 2026',
      ];

      final extraction = TranscriptTextParser.parse(
        horizontalRows: nonTranscriptRows,
        originalFilePath: '/tmp/blank_room.jpg',
        mimeType: 'image/jpeg',
        scale: GradingScale.ugcStandard4,
      );

      expect(extraction.courses, isEmpty);
      expect(extraction.overallConfidence, 0.0);
    });
  });

  group('NormalizedCropBox bounds invariants', () {
    test('enforces valid non-inverted normalized bounds during drag gestures', () {
      const box = NormalizedCropBox(
        left: 0.10,
        top: 0.10,
        right: 0.90,
        bottom: 0.90,
      );
      final clamped = box.copyWith(left: 0.98, right: 0.05);

      expect(clamped.left, lessThan(clamped.right));
      expect(clamped.width, closeTo(0.08, 1e-6));
    });
  });
}
