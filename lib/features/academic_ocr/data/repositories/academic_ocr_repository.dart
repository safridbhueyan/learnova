import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/errors/result.dart';
import '../../../../core/network/supabase_and_dio_providers.dart';
import '../../../../core/utils/grading_scale.dart';
import '../../../../src/core/models/semester_marksheet_model.dart';
import '../../../../src/core/models/subject_grade_model.dart';
import '../../../../src/core/services/database_helper.dart';
import '../../../../src/features/screens/marksheet/provider/marksheet_provider.dart';
import '../../../../src/features/screens/result_analyzer/provider/result_analyzer_provider.dart';
import '../../../../src/features/screens/student_profile/provider/student_profile_provider.dart';
import '../../domain/entities/ocr_result_models.dart';
import '../services/transcript_text_parser.dart';

/// Persists human-verified academic OCR results across:
/// 1. Local SQLite & Riverpod providers (`MarksheetNotifier`, `ResultAnalyzerNotifier`, `StudentProfileNotifier`)
/// 2. Private Supabase Storage (`academic-documents`) & PostgreSQL (`uploaded_documents`, `ocr_extractions`, `academic_semesters`, `academic_results`)
class AcademicOcrRepository {
  final Ref _ref;

  const AcademicOcrRepository(this._ref);

  Future<Result<void>> saveVerifiedExtraction({
    required OcrTranscriptExtraction extraction,
    required GradingScale scale,
    required bool replaceExistingSemester,
  }) async {
    if (extraction.courses.isEmpty) {
      return const FailureResult(
        ValidationFailure(
          message:
              'Add or verify at least one course row before saving this semester record.',
        ),
      );
    }

    try {
      // 1. Convert verified courses to CourseMark & SubjectGrade
      final courseMarks = extraction.courses.map((draft) {
        final estimatedTotal =
            draft.marksObtained ?? _estimateMarksFromBand(draft, scale);
        final mid = double.parse((estimatedTotal * 0.30).toStringAsFixed(1));
        final fin = double.parse((estimatedTotal * 0.50).toStringAsFixed(1));
        final quiz = double.parse(
          (estimatedTotal - mid - fin).clamp(0.0, 20.0).toStringAsFixed(1),
        );

        return CourseMark(
          courseCode: draft.courseCode.trim().toUpperCase(),
          courseTitle: draft.courseTitle.trim(),
          creditHours: draft.credits.round().clamp(1, 6),
          midtermMarks: mid,
          finalMarks: fin,
          quizAssignmentMarks: quiz,
          totalMarks: double.parse(estimatedTotal.toStringAsFixed(1)),
          letterGrade: draft.letterGrade.trim().toUpperCase(),
          gradePoint: draft.gradePoint,
        );
      }).toList();

      final subjectGrades = extraction.courses.map((draft) {
        return SubjectGrade(
          subjectName: draft.courseTitle.trim(),
          grade: draft.letterGrade.trim().toUpperCase(),
          gpa: draft.gradePoint,
          category: _friendlyDomainLabel(draft.subjectDomain),
        );
      }).toList();

      // 2. Commit to MarksheetNotifier + SQLite
      await _ref
          .read(marksheetProvider.notifier)
          .commitVerifiedSemesterCourses(
            semesterName: extraction.mappedSemesterSlot,
            verifiedCourses: courseMarks,
            replaceExistingSemester: replaceExistingSemester,
          );

      // 3. Commit to ResultAnalyzerNotifier + dynamic Career Tech Stack engine
      await _ref
          .read(resultAnalyzerProvider.notifier)
          .addScannedSubjectsFromOCR(subjectGrades);

      await DatabaseHelper.instance.insertMarksheetScan(
        extraction.croppedImagePath ?? extraction.originalFilePath,
        extraction.rawText,
      );

      // 4. Sync cumulative CGPA & university into StudentProfileNotifier
      final updatedCgpa = _ref.read(marksheetProvider).cumulativeCGPA;
      _ref.read(studentProfileProvider.notifier).updateAcademicInfo(
            university: extraction.detectedUniversity,
            semester: extraction.mappedSemesterSlot,
            cgpa: updatedCgpa > 0 ? updatedCgpa.toStringAsFixed(2) : null,
          );

      // 5. Sync to Private Supabase Storage + PostgreSQL tables when authenticated
      await _syncToSupabase(
        extraction: extraction,
        scale: scale,
        cumulativeCgpa: updatedCgpa,
        replaceExistingSemester: replaceExistingSemester,
      );

      return const Success(null);
    } catch (e) {
      return FailureResult(
        OcrExtractionFailure(
          message: 'Failed to save verified academic results: $e',
          cause: e,
        ),
      );
    }
  }

  Future<void> _syncToSupabase({
    required OcrTranscriptExtraction extraction,
    required GradingScale scale,
    required double cumulativeCgpa,
    required bool replaceExistingSemester,
  }) async {
    final client = _ref.read(supabaseClientProvider);
    final user = client?.auth.currentUser;
    if (client == null || user == null) return;

    try {
      String? documentId;
      String? ocrId;

      final uploadFile = File(extraction.originalFilePath);
      if (uploadFile.existsSync()) {
        final sizeBytes = await uploadFile.length();
        // Enforce 15 MB limit per Section 15 & bucket policy
        if (sizeBytes > 0 && sizeBytes <= 15728640) {
          final safeBase = p
              .basename(extraction.originalFilePath)
              .replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
          final storagePath =
              '${user.id}/${DateTime.now().millisecondsSinceEpoch}_$safeBase';

          await client.storage.from('academic-documents').upload(
                storagePath,
                uploadFile,
                fileOptions: FileOptions(
                  contentType: extraction.mimeType,
                  upsert: true,
                ),
              );

          final docRow = await client
              .from('uploaded_documents')
              .insert({
                'user_id': user.id,
                'document_type': 'grade_sheet',
                'storage_bucket': 'academic-documents',
                'storage_path': storagePath,
                'original_filename': safeBase,
                'mime_type': extraction.mimeType,
                'file_size_bytes': sizeBytes,
              })
              .select('id')
              .single();
          documentId = docRow['id'] as String?;

          if (documentId != null) {
            final ocrRow = await client
                .from('ocr_extractions')
                .insert({
                  'document_id': documentId,
                  'user_id': user.id,
                  'status': 'verified',
                  'raw_text': extraction.rawText,
                  'extracted_json': extraction.toStructuredJson(scale),
                  'overall_confidence': extraction.overallConfidence,
                  'detected_university': extraction.detectedUniversity,
                  'detected_semester':
                      extraction.detectedSemesterLabel ??
                      extraction.mappedSemesterSlot,
                  'detected_gpa': extraction.calculateVerifiedGpa(scale),
                  'reviewed_by_user': true,
                  'verified_at': DateTime.now().toUtc().toIso8601String(),
                  'processing_time_ms': extraction.processingTimeMs,
                })
                .select('id')
                .single();
            ocrId = ocrRow['id'] as String?;
          }
        }
      }

      final semIdx =
          TranscriptTextParser.canonicalSemesterSlots.indexOf(
            extraction.mappedSemesterSlot,
          ) +
          1;
      final semesterNumber = semIdx > 0 ? semIdx : 1;
      final sgpa = extraction.calculateVerifiedGpa(scale);
      final totalCredits = extraction.totalCredits;

      final semRow = await client
          .from('academic_semesters')
          .upsert(
            {
              'student_id': user.id,
              'semester_number': semesterNumber,
              'semester_label': extraction.mappedSemesterSlot,
              'semester_gpa': sgpa,
              'normalized_gpa': scale.normalizeGpa(sgpa),
              'total_credits': totalCredits,
              'earned_credits': totalCredits,
              'source_document_id': ?documentId,
              'source_ocr_id': ?ocrId,
              'is_verified': true,
            },
            onConflict: 'student_id,semester_number',
          )
          .select('id')
          .single();

      final semesterId = semRow['id'] as String;

      if (replaceExistingSemester) {
        await client
            .from('academic_results')
            .delete()
            .eq('semester_id', semesterId);
      }

      final coursePayloads = extraction.courses.map((c) {
        return {
          'semester_id': semesterId,
          'student_id': user.id,
          'course_code': c.courseCode.trim().toUpperCase(),
          'course_title': c.courseTitle.trim(),
          'subject_domain': c.subjectDomain,
          'credits': c.credits,
          'letter_grade': c.letterGrade.trim().toUpperCase(),
          'grade_point': c.gradePoint,
          'normalized_grade': scale.normalizeGpa(c.gradePoint),
          if (c.marksObtained != null) 'marks_obtained': c.marksObtained,
          'ocr_confidence': c.confidence,
          'is_manually_edited': c.isManuallyEdited,
        };
      }).toList();

      await client.from('academic_results').upsert(
            coursePayloads,
            onConflict: 'semester_id,course_code',
          );

      if (cumulativeCgpa > 0) {
        await client.from('student_profiles').upsert({
          'user_id': user.id,
          'current_cgpa': cumulativeCgpa,
          'normalized_cgpa': scale.normalizeGpa(cumulativeCgpa),
        });
      }
    } catch (e) {
      debugPrint('Supabase academic OCR cloud sync notice: $e');
    }
  }

  double _estimateMarksFromBand(ExtractedCourseDraft draft, GradingScale scale) {
    final band = scale.findByLetter(draft.letterGrade);
    if (band == null) return 75.0;
    return ((band.minMarks + band.maxMarks) / 2.0).clamp(0.0, 100.0);
  }

  String _friendlyDomainLabel(String domain) {
    return switch (domain) {
      'data_structures' => 'Data Structures',
      'algorithms' => 'Algorithms',
      'programming' => 'Programming',
      'databases' => 'Databases',
      'software_engineering' => 'Software Eng',
      'ai_ml' => 'AI & ML',
      'computer_networks' => 'Networks',
      'cloud_devops' => 'Cloud & DevOps',
      'security' => 'Cybersecurity',
      'design' => 'UI/UX Design',
      'mathematics' => 'Mathematics',
      'statistics' => 'Statistics',
      _ => 'Computer Science',
    };
  }
}

final academicOcrRepositoryProvider = Provider<AcademicOcrRepository>((ref) {
  return AcademicOcrRepository(ref);
});
